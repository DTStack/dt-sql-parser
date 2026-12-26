import { FlinkSQL } from 'src/parser/flink';
import { GenericSQL } from 'src/parser/generic';
import { SparkSQL } from 'src/parser/spark';
import { FlinkSqlLexer } from 'src/lib/flink/FlinkSqlLexer';
import { SparkSqlParser } from 'src/lib/spark/SparkSqlParser';
import { ErrorListener } from 'src/parser/common/parseErrorListener';
import { CommonTokenStream } from 'antlr4ng';

type DfaInterpreter = { decisionToDFA: Array<{ states: { length: number } }> };

const countDfaStates = (interpreter: DfaInterpreter) =>
    interpreter.decisionToDFA.reduce((count, dfa) => count + dfa.states.length, 0);

describe('BasicSQL unit tests', () => {
    const flink = new FlinkSQL();
    test('Create lexer', () => {
        const sql = 'SELECT * FROM tb1';
        const lexer = flink.createLexer(sql);

        expect(lexer).not.toBeUndefined();
        expect(lexer).not.toBeNull();
    });

    test('Create lexer with errorListener', () => {
        const sql = '袋鼠云数栈UED团队';
        const errors = [];
        const errorListener: ErrorListener = (err) => {
            errors.push(err);
        };
        const lexer = flink.createLexer(sql, errorListener);
        const tokenStream = new CommonTokenStream(lexer);
        tokenStream.fill();
        expect(errors.length).not.toBe(0);
    });

    test('Create parser', () => {
        const sql = 'SELECT * FROM tb1';
        const parser = flink.createParser(sql);

        expect(parser).not.toBeUndefined();
        expect(parser).not.toBeNull();
    });

    test('Create parser with errorListener (lexer error)', () => {
        const sql = '袋鼠云数栈UED团队';
        const errors = [];
        const errorListener: ErrorListener = (err) => {
            errors.push(err);
        };
        const parser = flink.createParser(sql, errorListener);
        parser.program();
        expect(errors.length).not.toBe(0);
    });

    test('Create parser with errorListener (parse error)', () => {
        const sql = 'SHOW TA';
        const errors = [];
        const errorListener: ErrorListener = (err) => {
            errors.push(err);
        };
        const parser = flink.createParser(sql, errorListener);
        parser.program();
        expect(errors.length).not.toBe(0);
    });

    test('Parse right input', () => {
        const sql = 'SELECT * FROM tb1';
        const errors = [];
        const errorListener: ErrorListener = (err) => {
            errors.push(err);
        };
        const parseTree = flink.parse(sql, errorListener);

        expect(parseTree).not.toBeUndefined();
        expect(parseTree).not.toBeNull();
        expect(errors.length).toBe(0);
    });

    test('Parse wrong input', () => {
        const sql = '袋鼠云数栈UED团队';
        const errors = [];
        const errorListener: ErrorListener = (err) => {
            errors.push(err);
        };
        const parseTree = flink.parse(sql, errorListener);

        expect(parseTree).not.toBeUndefined();
        expect(parseTree).not.toBeNull();
        expect(errors.length).not.toBe(0);
    });

    test('validateAndGetTree parses valid SQL only once and reuses the tree', () => {
        const parser = new SparkSQL();
        const sql = 'SELECT id FROM orders';
        const program = jest.spyOn(SparkSqlParser.prototype, 'program');
        try {
            const { errors, tree } = parser.validateAndGetTree(sql);
            expect(errors).toEqual([]);
            expect(parser.validateAndGetTree(sql).tree).toBe(tree);
            expect(program).toHaveBeenCalledTimes(1);
        } finally {
            program.mockRestore();
        }
    });

    test('validateAndGetTree preserves multi-statement diagnostics and the full parse tree', () => {
        const sql = 'SELCT 1;\nSELCT 2;';
        const reference = new SparkSQL();
        const expectedErrors = reference.validate(sql);
        const expectedTree = reference.parse(sql, () => {});
        const recognizer = reference.createParser(sql);
        const { errors, tree } = new SparkSQL().validateAndGetTree(sql);

        expect(errors).toHaveLength(2);
        expect(errors).toEqual(expectedErrors);
        expect(tree.toStringTree(recognizer)).toBe(expectedTree.toStringTree(recognizer));
    });

    test('validateAndGetTree returns the current tree when diagnostics are disabled', () => {
        const parser = new GenericSQL({ diagnostics: false });
        parser.getAllTokens('SELECT 1');
        const sql = 'SELECT * FROM';
        const { errors, tree } = parser.validateAndGetTree(sql);

        expect(errors).toEqual([]);
        expect(tree.getText()).toBe(parser.parse(sql, () => {}).getText());
        expect(parser.getParsedInput()).toBe('SELECT 1');
    });

    test('Reset shared DFA caches and reparse the same input', () => {
        const parser = new FlinkSQL();
        const sql = 'SELECT a, b FROM tbl1 WHERE a = 1 ORDER BY b';

        expect(parser.validate(sql)).toHaveLength(0);

        const parserInternals = parser as unknown as {
            _lexer: { interpreter: DfaInterpreter };
            _parser: { interpreter: DfaInterpreter };
        };

        expect(countDfaStates(parserInternals._lexer.interpreter)).toBeGreaterThan(0);
        expect(countDfaStates(parserInternals._parser.interpreter)).toBeGreaterThan(0);

        parser.resetDfaCache();

        expect(countDfaStates(parserInternals._lexer.interpreter)).toBe(0);
        expect(countDfaStates(parserInternals._parser.interpreter)).toBe(0);
        expect(parser.getParsedInput()).toBe('');

        expect(parser.validate(sql)).toHaveLength(0);
        expect(countDfaStates(parserInternals._lexer.interpreter)).toBeGreaterThan(0);
        expect(countDfaStates(parserInternals._parser.interpreter)).toBeGreaterThan(0);
    });

    test('Get All tokens', () => {
        const sql = 'SELECT * FROM tbl1;';
        const tokens = flink.getAllTokens(sql);

        expect(tokens.length).toBe(8);
        expect(tokens[0].type).toBe(FlinkSqlLexer.KW_SELECT);
        expect(tokens[1].type).toBe(FlinkSqlLexer.WHITE_SPACE);
        expect(tokens[2].type).toBe(FlinkSqlLexer.ASTERISK_SIGN);
        expect(tokens[3].type).toBe(FlinkSqlLexer.WHITE_SPACE);
        expect(tokens[4].type).toBe(FlinkSqlLexer.KW_FROM);
        expect(tokens[5].type).toBe(FlinkSqlLexer.WHITE_SPACE);
        expect(tokens[6].type).toBe(FlinkSqlLexer.ID_LITERAL);
        expect(tokens[7].type).toBe(FlinkSqlLexer.SEMICOLON);
    });

    test('Get All tokens with error', () => {
        const sql = '袋鼠云数栈UED团队';
        const tokens = flink.getAllTokens(sql);
        expect(tokens.length).toBe(1);
        expect(tokens[0].type).toBe(FlinkSqlLexer.ID_LITERAL);
    });

    test('Split sql', () => {
        const sql = 'SHOW TABLES;\nSELECT * FROM tb;';
        const sqlSlices = flink.splitSQLByStatement(sql);

        expect(sqlSlices.length).toBe(2);

        expect(sqlSlices[0].text).toBe('SHOW TABLES;');
        expect(sql.slice(sqlSlices[0].startIndex, sqlSlices[0].endIndex + 1)).toBe(
            sqlSlices[0].text
        );
        expect(sqlSlices[0].startLine).toBe(1);
        expect(sqlSlices[0].endLine).toBe(1);

        expect(sqlSlices[1].text).toBe('SELECT * FROM tb;');
        expect(sql.slice(sqlSlices[1].startIndex, sqlSlices[1].endIndex + 1)).toBe(
            sqlSlices[1].text
        );
        expect(sqlSlices[1].startLine).toBe(2);
        expect(sqlSlices[1].endLine).toBe(2);
    });

    test('Split sql with errors', () => {
        const sql = 'SHOW TABLES;\nSELECT * FOM tb;';
        const sqlSlices = flink.splitSQLByStatement(sql);

        expect(sqlSlices).toBeNull();
    });
});
