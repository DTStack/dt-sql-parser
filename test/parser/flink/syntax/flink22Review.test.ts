import { AttrName } from 'src/parser/common/entityCollector';
import { EntityContextType } from 'src/parser/common/types';
import { FlinkSQL } from 'src/parser/flink';
import { readSQL } from 'test/helper';

describe('Flink 2.2 review regressions', () => {
    const flink = new FlinkSQL();

    test.each(readSQL(__dirname, 'flink22Review.sql'))('%s', (sql) => {
        expect(flink.validate(sql)).toEqual([]);
        expect(flink.splitSQLByStatement(sql)).toHaveLength(1);
    });

    test.each(readSQL(__dirname, 'flink22ReviewInvalid.sql'))('reports invalid SQL: %s', (sql) => {
        expect(flink.validate(sql).length).toBeGreaterThan(0);
    });

    test.each([
        'ML_PREDICT(TABLE features, MODEL m, DESCRIPTOR(x))',
        'VECTOR_SEARCH(TABLE features, DESCRIPTOR(x), ARRAY[1, 2], 3)',
    ])('isolates the input table of %s from the outer projection', (call) => {
        const sql = `SELECT x FROM ${call} AS pred`;
        const tablesAt = (column: number) =>
            flink
                .getAllEntities(sql, { lineNumber: 1, column })
                ?.filter((entity) => entity.entityContextType === EntityContextType.TABLE);

        const outer = tablesAt(8);
        expect(outer).toContainEqual(
            expect.objectContaining({ text: 'features', isAccessible: false })
        );
        expect(outer).toContainEqual(
            expect.objectContaining({
                [AttrName.alias]: expect.objectContaining({ text: 'pred' }),
                relatedEntities: expect.arrayContaining([
                    expect.objectContaining({ text: 'features', isAccessible: false }),
                ]),
            })
        );
        expect(
            outer
                ?.filter((entity) => entity.isAccessible)
                .map((entity) => entity[AttrName.alias]?.text)
        ).toEqual(['pred']);

        const inner = tablesAt(sql.indexOf('features') + 2);
        expect(inner?.filter((entity) => entity.isAccessible).map((entity) => entity.text)).toEqual(
            ['features']
        );
    });
});
