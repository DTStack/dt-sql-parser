import fs from 'fs';
import path from 'path';
import { AttrName, StmtContextType } from 'src/parser/common/entityCollector';
import { EntityContextType } from 'src/parser/common/types';
import { FlinkEntityCollector, FlinkSQL } from 'src/parser/flink';
import { readSQL } from 'test/helper';

describe('Flink 2.2 SQL syntax', () => {
    const flink = new FlinkSQL();

    test.each(readSQL(__dirname, 'flink22.sql'))('%s', (sql) => {
        expect(flink.validate(sql)).toEqual([]);
        expect(flink.splitSQLByStatement(sql)).toHaveLength(1);
    });

    test.each(readSQL(__dirname, 'flink22Invalid.sql'))('reports invalid SQL: %s', (sql) => {
        expect(flink.validate(sql).length).toBeGreaterThan(0);
    });

    test('validates and splits the customer model inference script', () => {
        const sql = fs.readFileSync(
            path.join(__dirname, 'fixtures', 'modelInference.sql'),
            'utf-8'
        );
        expect(flink.validate(sql)).toEqual([]);
        expect(flink.splitSQLByStatement(sql)).toHaveLength(4);

        const invalid = sql.replace("'provider' = 'dashscope'", "'provider' 'dashscope'");
        expect(flink.validate(invalid).length).toBeGreaterThan(0);
        expect(flink.validate(sql)).toEqual([]);
    });

    test('collects the materialized table and keeps the TVF alias on the function result', () => {
        const sql = `CREATE MATERIALIZED TABLE stats COMMENT 'results' AS
            SELECT * FROM ML_PREDICT(TABLE features, MODEL text_model, DESCRIPTOR(x)) AS predictions;`;
        const collector = new FlinkEntityCollector(sql);
        flink.listen(collector, flink.parse(sql));

        const entities = collector.getEntities();
        expect(entities).toEqual(
            expect.arrayContaining([
                expect.objectContaining({
                    text: 'stats',
                    entityContextType: EntityContextType.TABLE_CREATE,
                    belongStmt: expect.objectContaining({
                        stmtContextType: StmtContextType.CREATE_TABLE_STMT,
                    }),
                    [AttrName.comment]: expect.objectContaining({ text: "'results'" }),
                }),
                expect.objectContaining({
                    text: expect.stringMatching(/^ML_PREDICT\(/),
                    entityContextType: EntityContextType.TABLE,
                    [AttrName.alias]: expect.objectContaining({ text: 'predictions' }),
                }),
            ])
        );
        const inputTable = entities.find((entity) => entity.text === 'features');
        expect(inputTable?.entityContextType).toBe(EntityContextType.TABLE);
        expect(inputTable).not.toHaveProperty(AttrName.alias);
    });
});
