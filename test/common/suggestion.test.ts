import { ParserRuleContext } from 'antlr4ng';

import {
    FlinkSQL,
    GenericSQL,
    HiveSQL,
    ImpalaSQL,
    MySQL,
    PostgreSQL,
    SparkSQL,
    TrinoSQL,
} from 'src/parser';
import { EntityContextType } from 'src/parser/common/types';

const dialects = [
    ['MySQL', () => new MySQL()],
    ['FlinkSQL', () => new FlinkSQL()],
    ['SparkSQL', () => new SparkSQL()],
    ['HiveSQL', () => new HiveSQL()],
    ['PostgreSQL', () => new PostgreSQL()],
    ['TrinoSQL', () => new TrinoSQL()],
    ['ImpalaSQL', () => new ImpalaSQL()],
    ['GenericSQL', () => new GenericSQL()],
] as const;

// 用 | 标记光标，覆盖光标位于语句中间的补全场景
function suggestAtCaret(parser: Pick<MySQL, 'getSuggestionAtCaretPosition'>, input: string) {
    return parser.getSuggestionAtCaretPosition(input.replace('|', ''), {
        lineNumber: 1,
        column: input.indexOf('|') + 1,
    });
}

test.each(dialects)(
    '%s exposes each top-level statement as a direct program child',
    (_, createParser) => {
        const parseTree = createParser().parse('SELECT * FROM t; SELECT * FROM u');
        const topLevelStatements =
            parseTree.children?.filter((child) => child instanceof ParserRuleContext) ?? [];

        expect(topLevelStatements).toHaveLength(2);
        expect(topLevelStatements.map((statement) => statement.getText())).toEqual([
            'SELECT*FROMt;',
            'SELECT*FROMu',
        ]);
    }
);

describe.each(dialects)('%s suggestion at caret position', (_, createParser) => {
    const parser = createParser();

    test.each([
        ['SELECT * FROM db.|', EntityContextType.TABLE, 'db'],
        ['SELECT * FROM db.|tbl', EntityContextType.TABLE, 'db'],
        ['SELECT t.| FROM tbl t', EntityContextType.COLUMN, 't'],
        ['SELECT * FROM tbl t WHERE t.|', EntityContextType.COLUMN, 't'],
        ['SELECT SUM(t.|id) FROM tbl t', EntityContextType.COLUMN, 't'],
        ['SELECT * FROM tbl t WHERE id=t.|id', EntityContextType.COLUMN, 't'],
        ['SELECT t.id + t.|id FROM tbl t', EntityContextType.COLUMN, 't'],
        ['SELECT 1; SELECT * FROM db.|', EntityContextType.TABLE, 'db'],
        ['SELECT * FROM tbl WHERE EXISTS (SELECT * FROM db.|)', EntityContextType.TABLE, 'db'],
    ])('keeps the qualified name without keywords in %s', (input, type, qualifier) => {
        const result = suggestAtCaret(parser, input);
        const ranges = result?.syntax
            .filter((item) => item.syntaxContextType === type)
            .map((item) => item.wordRanges.map((word) => word.text));

        expect(ranges).toContainEqual([qualifier, '.']);
        expect(result?.keywords).toEqual([]);
    });

    test('suggests clauses only after completing the qualified table name', () => {
        expect(suggestAtCaret(parser, 'SELECT * FROM db.my|')?.keywords).toEqual([]);
        expect(suggestAtCaret(parser, 'SELECT * FROM db.tbl |')?.keywords).toContain('WHERE');
    });

    test.each(['SELECT 1.|', "SELECT 'str'.|", 'SELECT TRUE.|', 'SELECT NULL.|', 'SELECT .|'])(
        'keeps keywords outside a qualified name in %s',
        (input) => {
            expect(suggestAtCaret(parser, input)?.keywords.length).toBeGreaterThan(0);
        }
    );

    test('only suggests keywords for the current statement', () => {
        const sql = 'SELECT * FROM t ';
        const keywords = parser.getSuggestionAtCaretPosition(sql, {
            lineNumber: 1,
            column: sql.length + 1,
        })?.keywords;

        expect(keywords).toContain('WHERE');
        expect(keywords).not.toContain('SELECT');
    });

    test('does not suggest a new statement for an incomplete word', () => {
        const sql = 'SELECT * FROM t  s';
        const keywords = parser.getSuggestionAtCaretPosition(sql, {
            lineNumber: 1,
            column: sql.length + 1,
        })?.keywords;

        expect(keywords).not.toContain('SELECT');
    });

    test('suggests a new statement after semicolon', () => {
        const sql = 'SELECT * FROM t; ';
        const keywords = parser.getSuggestionAtCaretPosition(sql, {
            lineNumber: 1,
            column: sql.length + 1,
        })?.keywords;

        expect(keywords).toContain('SELECT');
    });

    test('only suggests keywords for the second statement', () => {
        const sql = 'SELECT * FROM t; SELECT * FROM u ';
        const keywords = parser.getSuggestionAtCaretPosition(sql, {
            lineNumber: 1,
            column: sql.length + 1,
        })?.keywords;

        expect(keywords).toContain('WHERE');
        expect(keywords).not.toContain('SELECT');
    });

    test('filters final keyword suggestions', () => {
        const sql = 'SELECT * FROM t; ';
        const keywordFilter = jest.fn((keyword: string) => keyword !== 'SELECT');
        const keywords = parser.getSuggestionAtCaretPosition(
            sql,
            {
                lineNumber: 1,
                column: sql.length + 1,
            },
            { keywordFilter }
        )?.keywords;

        expect(keywordFilter).toHaveBeenCalledWith('SELECT');
        expect(keywords).not.toContain('SELECT');
    });

    test('supports keyword whitelist', () => {
        const sql = 'SELECT * FROM t ';
        const keywords = parser.getSuggestionAtCaretPosition(
            sql,
            {
                lineNumber: 1,
                column: sql.length + 1,
            },
            { keywordFilter: (keyword) => keyword === 'WHERE' }
        )?.keywords;

        expect(keywords).toEqual(['WHERE']);
    });

    test('filters combined keyword by final text', () => {
        const sql = 'SELECT * FROM t ';
        const keywords = parser.getSuggestionAtCaretPosition(
            sql,
            {
                lineNumber: 1,
                column: sql.length + 1,
            },
            { keywordFilter: (keyword) => keyword !== 'ORDER BY' }
        )?.keywords;

        expect(keywords).toContain('ORDER');
        expect(keywords).not.toContain('ORDER BY');
    });

    test('does not filter syntax suggestions', () => {
        const sql = 'SELECT * FROM ';
        const caretPosition = {
            lineNumber: 1,
            column: sql.length + 1,
        };
        const originalSuggestions = parser.getSuggestionAtCaretPosition(sql, caretPosition);
        const filteredSuggestions = parser.getSuggestionAtCaretPosition(sql, caretPosition, {
            keywordFilter: () => false,
        });

        expect(originalSuggestions?.syntax.length).toBeGreaterThan(0);
        expect(filteredSuggestions?.keywords).toEqual([]);
        expect(filteredSuggestions?.syntax).toEqual(originalSuggestions?.syntax);
    });

    test('propagates keyword filter errors', () => {
        const sql = 'SELECT * FROM t ';

        expect(() =>
            parser.getSuggestionAtCaretPosition(
                sql,
                {
                    lineNumber: 1,
                    column: sql.length + 1,
                },
                {
                    keywordFilter: () => {
                        throw new Error('keyword filter failed');
                    },
                }
            )
        ).toThrow('keyword filter failed');
    });
});

test.each([
    ['FlinkSQL', '123', new FlinkSQL()],
    ['GenericSQL', 'true', new GenericSQL()],
    ['GenericSQL', 'false', new GenericSQL()],
    ['SparkSQL', 'true', new SparkSQL()],
    ['SparkSQL', 'false', new SparkSQL()],
    ['SparkSQL', 'null', new SparkSQL()],
] as const)('%s recognizes %s as a qualifier only in a table path', (_, name, parser) => {
    const result = suggestAtCaret(parser, `SELECT * FROM ${name}.|tbl`);
    const table = result?.syntax.find((item) => item.syntaxContextType === EntityContextType.TABLE);
    expect(table?.wordRanges.map((word) => word.text)).toEqual([name, '.']);
    expect(result?.keywords).toEqual([]);
    expect(suggestAtCaret(parser, `SELECT ${name}.|`)?.keywords.length).toBeGreaterThan(0);
    expect(suggestAtCaret(parser, `SELECT * FROM ${name}.tbl |`)?.keywords).toContain('WHERE');
});

test.each([
    'SELECT SUM(db.t.|) FROM tbl t',
    'SELECT SUM(a.id + db.t.|id) FROM tbl t',
    'SELECT SUM(db.t /* comment */ .|id) FROM tbl t',
    'SELECT * FROM tbl t WHERE id IN (db.t.|id)',
])('FlinkSQL restores only the qualified operand in %s', (input) => {
    const result = suggestAtCaret(new FlinkSQL(), input);
    const columns = result?.syntax.filter(
        (item) => item.syntaxContextType === EntityContextType.COLUMN
    );
    expect(columns?.map((item) => item.wordRanges.map((word) => word.text))).toEqual([
        ['db', '.', 't', '.'],
    ]);
    expect(result?.keywords).toEqual([]);
});

test.each(['SELECT SUM(1.|)', "SELECT SUM('str'.|)", 'SELECT SUM(.|)'])(
    'FlinkSQL does not infer a qualified column in %s',
    (input) => {
        expect(suggestAtCaret(new FlinkSQL(), input)?.keywords.length).toBeGreaterThan(0);
    }
);

test('PostgreSQL keeps existing select candidates in order and adds missing arithmetic columns', () => {
    const parser = new PostgreSQL();
    const simple = suggestAtCaret(parser, 'SELECT t.|id FROM tbl t');
    expect(simple?.syntax.map((item) => item.syntaxContextType)).toEqual([
        EntityContextType.FUNCTION,
        EntityContextType.COLUMN,
    ]);
    const arithmetic = suggestAtCaret(parser, 'SELECT t.id + t.|id FROM tbl t');
    expect(arithmetic?.syntax.map((item) => item.syntaxContextType)).toMatchUnorderedArray([
        EntityContextType.FUNCTION,
        EntityContextType.COLUMN,
    ]);
});

test('GenericSQL preserves all parts of a qualified column in a select item', () => {
    const parser = new GenericSQL();
    const result = suggestAtCaret(parser, 'SELECT db.t.| FROM db.tbl t');
    expect(result?.syntax.map((item) => item.syntaxContextType)).toEqual([
        EntityContextType.COLUMN,
    ]);
    expect(result?.syntax[0].wordRanges.map((word) => word.text)).toEqual(['db', '.', 't', '.']);
    expect(result?.keywords).toEqual([]);
    expect(
        suggestAtCaret(parser, 'SELECT * FROM db.|')?.syntax.map((item) => item.syntaxContextType)
    ).toEqual([EntityContextType.TABLE]);
});

test.each([
    ['SELECT DISTINCT .|a FROM a', 'BINARY'],
    ['SELECT ALL .|col FROM a', 'BINARY'],
    ['SELECT x FROM t WHERE NOT .|x', 'TRUE'],
])('MySQL keeps keywords when a modifier or operator precedes the dot in %s', (input, keyword) => {
    expect(suggestAtCaret(new MySQL(), input)?.keywords).toContain(keyword);
});

describe.each(['SQL_CACHE', 'SQL_NO_CACHE', 'SQL_BUFFER_RESULT'])(
    'MySQL %s as a qualifier',
    (name) => {
        test.each([
            [EntityContextType.COLUMN, `SELECT ${name}.|id FROM tbl AS ${name}`],
            [EntityContextType.TABLE, `SELECT * FROM ${name}.|tbl`],
        ])('keeps the %s candidate without keywords', (type, input) => {
            const result = suggestAtCaret(new MySQL(), input);
            const candidate = result?.syntax.find((item) => item.syntaxContextType === type);
            expect(candidate?.wordRanges.map((word) => word.text)).toEqual([name, '.']);
            expect(result?.keywords).toEqual([]);
        });
    }
);

test('MySQL preserves function and column candidates without calling the keyword filter', () => {
    const keywordFilter = jest.fn(() => true);
    const result = new MySQL().getSuggestionAtCaretPosition(
        'SELECT t. FROM tbl t',
        { lineNumber: 1, column: 10 },
        { keywordFilter }
    );
    expect(result?.syntax.map((item) => item.syntaxContextType)).toMatchUnorderedArray([
        EntityContextType.FUNCTION,
        EntityContextType.COLUMN,
    ]);
    expect(result?.keywords).toEqual([]);
    expect(keywordFilter).not.toHaveBeenCalled();
});

test('recognizes quoted, non-reserved and dialect-specific identifiers before the dot', () => {
    expect(suggestAtCaret(new MySQL(), 'SELECT DISTINCT t.|a FROM tbl t')?.keywords).toEqual([]);
    expect(suggestAtCaret(new MySQL(), 'SELECT `ALL`.|a FROM tbl `ALL`')?.keywords).toEqual([]);
    expect(suggestAtCaret(new MySQL(), 'SELECT * FROM `123`.|')?.keywords).toEqual([]);
    expect(suggestAtCaret(new MySQL(), 'SELECT * FROM user.|')?.keywords).toEqual([]);
    expect(suggestAtCaret(new ImpalaSQL(), 'SELECT * FROM foo:bar.|')?.keywords).toEqual([]);
});

test('keeps the original keywords in privilege levels and configuration keys', () => {
    expect(suggestAtCaret(new MySQL(), 'GRANT SELECT ON db.|')?.keywords).toEqual(['TO']);
    expect(suggestAtCaret(new HiveSQL(), 'SET spark.sql.|')?.keywords).toEqual([]);
});

test('does not add root-absent statement-start keywords to a MySQL nested query', () => {
    const parser = new MySQL();
    const sql = 'SELECT * FROM t WHERE EXISTS (';
    const keywords = parser.getSuggestionAtCaretPosition(sql, {
        lineNumber: 1,
        column: sql.length + 1,
    })?.keywords;

    expect(keywords).not.toContain('CREATE');
    expect(keywords).not.toContain('ALTER');
    expect(keywords).not.toContain('DROP');
    expect(keywords).not.toContain('INSERT');
    expect(keywords).not.toContain('CALL');
});

test('keeps MySQL combined keywords from the current statement', () => {
    const parser = new MySQL();
    const sql = 'SELECT * FROM t ';
    const keywords = parser.getSuggestionAtCaretPosition(sql, {
        lineNumber: 1,
        column: sql.length + 1,
    })?.keywords;

    expect(keywords).toContain('LOCK IN SHARE MODE');
});

test('keeps Impala combined keywords from the current statement', () => {
    const parser = new ImpalaSQL();
    const sql = 'CREATE TABLE t (id INT) ';
    const keywords = parser.getSuggestionAtCaretPosition(sql, {
        lineNumber: 1,
        column: sql.length + 1,
    })?.keywords;

    expect(keywords).toContain('WITH SERDEPROPERTIES');
});
