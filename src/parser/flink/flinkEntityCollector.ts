import {
    AtomExpressionTableContext,
    AtomFunctionTableContext,
    CatalogPathContext,
    CatalogPathCreateContext,
    ColumnNameCreateContext,
    ColumnProjectItemContext,
    CreateCatalogContext,
    CreateDatabaseContext,
    CreateFunctionContext,
    CreateMaterializedTableContext,
    CreateTableContext,
    CreateViewContext,
    DatabasePathContext,
    DatabasePathCreateContext,
    FunctionNameCreateContext,
    InsertStatementContext,
    MetadataColumnDefinitionContext,
    OverWindowItemContext,
    PhysicalColumnDefinitionContext,
    QueryStatementContext,
    SelectExpressionColumnNameContext,
    SelectListContext,
    SelectLiteralColumnNameContext,
    SelectWindowItemColumnNameContext,
    SqlStatementContext,
    TableAllColumnsContext,
    TableArgumentContext,
    TablePathContext,
    TablePathCreateContext,
    TableReferenceContext,
    ViewPathContext,
    ViewPathCreateContext,
    WithItemContext,
} from '../../lib/flink/FlinkSqlParser';
import { FlinkSqlParserListener } from '../../lib/flink/FlinkSqlParserListener';
import {
    AttrName,
    ColumnDeclareType,
    CommonEntityContext,
    EntityCollector,
    isCommonEntityContext,
    StmtContextType,
    TableDeclareType,
} from '../common/entityCollector';
import { EntityContextType } from '../common/types';

export class FlinkEntityCollector extends EntityCollector implements FlinkSqlParserListener {
    private readonly tableFunctionInputs: CommonEntityContext[][] = [];

    /** ====== Entity Begin */
    exitCatalogPathCreate(ctx: CatalogPathCreateContext) {
        this.pushEntity(ctx, EntityContextType.CATALOG_CREATE);
    }

    exitCatalogPath(ctx: CatalogPathContext) {
        this.pushEntity(ctx, EntityContextType.CATALOG);
    }

    exitDatabasePathCreate(ctx: DatabasePathCreateContext) {
        this.pushEntity(ctx, EntityContextType.DATABASE_CREATE, [
            {
                attrName: AttrName.comment,
                endContextList: [CreateDatabaseContext.name],
            },
        ]);
    }

    exitDatabasePath(ctx: DatabasePathContext) {
        this.pushEntity(ctx, EntityContextType.DATABASE);
    }

    // 表参数使用独立作用域，子查询已有自己的作用域
    enterTableArgument(ctx: TableArgumentContext) {
        if (ctx.tablePath()) {
            this.pushStmt(ctx, StmtContextType.SELECT_STMT);
        }
    }

    exitTableArgument(ctx: TableArgumentContext) {
        if (ctx.tablePath()) {
            this.popStmt();
        }
    }

    exitTablePath(ctx: TablePathContext) {
        const table = this.pushEntity(
            ctx,
            EntityContextType.TABLE,
            [
                {
                    attrName: AttrName.alias,
                    endContextList: [TableArgumentContext.name, TableReferenceContext.name],
                },
            ],
            {
                declareType: TableDeclareType.LITERAL,
            }
        );
        if (ctx.parent instanceof TableArgumentContext && table && isCommonEntityContext(table)) {
            this.tableFunctionInputs.at(-1)?.push(table);
        }
    }

    enterAtomFunctionTable() {
        this.tableFunctionInputs.push([]);
    }

    exitAtomFunctionTable(ctx: AtomFunctionTableContext) {
        const inputs = this.tableFunctionInputs.pop();
        const table = this.pushEntity(
            ctx,
            EntityContextType.TABLE,
            [
                {
                    attrName: AttrName.alias,
                    endContextList: [TableReferenceContext.name],
                },
            ],
            {
                declareType: TableDeclareType.EXPRESSION,
            }
        );
        if (inputs?.length && table && isCommonEntityContext(table)) {
            table.relatedEntities = inputs;
        }
    }

    protected override attachQueryResultToTable(
        table: CommonEntityContext,
        queryResults: CommonEntityContext[]
    ): void {
        const tableInputs = table.relatedEntities;
        super.attachQueryResultToTable(table, queryResults);
        if (tableInputs?.length) {
            table.relatedEntities = [
                ...new Set([...tableInputs, ...(table.relatedEntities ?? [])]),
            ];
        }
    }

    exitAtomExpressionTable(ctx: AtomExpressionTableContext) {
        this.pushEntity(
            ctx,
            EntityContextType.TABLE,
            [
                {
                    attrName: AttrName.alias,
                    endContextList: [TableReferenceContext.name],
                },
            ],
            {
                declareType: TableDeclareType.EXPRESSION,
            }
        );
    }

    exitTablePathCreate(ctx: TablePathCreateContext) {
        this.pushEntity(ctx, EntityContextType.TABLE_CREATE, [
            {
                attrName: AttrName.comment,
                endContextList: [CreateTableContext.name, CreateMaterializedTableContext.name],
            },
        ]);
    }

    exitWithItem(ctx: WithItemContext) {
        this.collectCte(
            ctx,
            ctx.identifier(),
            ctx.queryStatement(),
            ctx.stop?.tokenIndex ?? -1,
            ctx.columnName()
        );
    }

    exitViewPath(ctx: ViewPathContext) {
        this.pushEntity(ctx, EntityContextType.VIEW);
    }

    exitViewPathCreate(ctx: ViewPathCreateContext) {
        this.pushEntity(ctx, EntityContextType.VIEW_CREATE, [
            {
                attrName: AttrName.comment,
                endContextList: [CreateViewContext.name],
            },
        ]);
    }

    exitFunctionNameCreate(ctx: FunctionNameCreateContext) {
        this.pushEntity(ctx, EntityContextType.FUNCTION_CREATE);
    }

    exitSelectList(ctx: SelectListContext) {
        this.pushEntity(ctx, EntityContextType.QUERY_RESULT);
    }

    /** Column entity rules */
    exitColumnNameCreate(ctx: ColumnNameCreateContext) {
        this.pushEntity(ctx, EntityContextType.COLUMN_CREATE, [
            {
                attrName: AttrName.comment,
                endContextList: [
                    PhysicalColumnDefinitionContext.name,
                    MetadataColumnDefinitionContext.name,
                ],
            },
            {
                attrName: AttrName.colType,
                endContextList: [
                    PhysicalColumnDefinitionContext.name,
                    MetadataColumnDefinitionContext.name,
                ],
            },
        ]);
    }

    exitSelectLiteralColumnName(ctx: SelectLiteralColumnNameContext) {
        this.pushEntity(
            ctx,
            EntityContextType.COLUMN,
            [
                {
                    attrName: AttrName.alias,
                    endContextList: [ColumnProjectItemContext.name],
                },
            ],
            {
                declareType: ColumnDeclareType.LITERAL,
            }
        );
    }

    exitSelectExpressionColumnName(ctx: SelectExpressionColumnNameContext) {
        this.pushEntity(
            ctx,
            EntityContextType.COLUMN,
            [
                {
                    attrName: AttrName.alias,
                    endContextList: [ColumnProjectItemContext.name],
                },
            ],
            {
                declareType: ColumnDeclareType.EXPRESSION,
            }
        );
    }

    exitSelectWindowItemColumnName(ctx: SelectWindowItemColumnNameContext) {
        this.pushEntity(
            ctx,
            EntityContextType.COLUMN,
            [
                {
                    attrName: AttrName.alias,
                    endContextList: [ColumnProjectItemContext.name, OverWindowItemContext.name],
                },
            ],
            {
                declareType: ColumnDeclareType.EXPRESSION,
            }
        );
    }

    exitTableAllColumns(ctx: TableAllColumnsContext) {
        this.pushEntity(
            ctx,
            EntityContextType.COLUMN,
            [
                {
                    attrName: AttrName.alias,
                    endContextList: [ColumnProjectItemContext.name],
                },
            ],
            {
                declareType: ColumnDeclareType.ALL,
            }
        );
    }

    /** ===== Statement begin */
    enterSqlStatement(ctx: SqlStatementContext) {
        this.pushStmt(ctx, StmtContextType.COMMON_STMT);
    }

    exitSqlStatement(ctx: SqlStatementContext) {
        this.popStmt();
    }

    enterCreateCatalog(ctx: CreateCatalogContext) {
        this.pushStmt(ctx, StmtContextType.CREATE_CATALOG_STMT);
    }

    exitCreateCatalog(ctx: CreateCatalogContext) {
        this.popStmt();
    }

    enterCreateDatabase(ctx: CreateDatabaseContext) {
        this.pushStmt(ctx, StmtContextType.CREATE_DATABASE_STMT);
    }

    exitCreateDatabase(ctx: CreateDatabaseContext) {
        this.popStmt();
    }

    enterCreateTable(ctx: CreateTableContext) {
        this.pushStmt(ctx, StmtContextType.CREATE_TABLE_STMT);
    }

    exitCreateTable(ctx: CreateTableContext) {
        this.popStmt();
    }

    enterCreateMaterializedTable(ctx: CreateMaterializedTableContext) {
        this.pushStmt(ctx, StmtContextType.CREATE_TABLE_STMT);
    }

    exitCreateMaterializedTable(ctx: CreateMaterializedTableContext) {
        this.popStmt();
    }

    enterCreateView(ctx: CreateViewContext) {
        this.pushStmt(ctx, StmtContextType.CREATE_VIEW_STMT);
    }

    exitCreateView(ctx: CreateViewContext) {
        this.popStmt();
    }

    enterQueryStatement(ctx: QueryStatementContext) {
        this.pushStmt(ctx, StmtContextType.SELECT_STMT);
    }

    exitQueryStatement(ctx: QueryStatementContext) {
        this.popStmt();
    }

    enterCreateFunction(ctx: CreateFunctionContext) {
        this.pushStmt(ctx, StmtContextType.CREATE_FUNCTION_STMT);
    }

    exitCreateFunction(ctx: CreateFunctionContext) {
        this.popStmt();
    }

    enterInsertStatement(ctx: InsertStatementContext) {
        this.pushStmt(ctx, StmtContextType.INSERT_STMT);
    }

    exitInsertStatement(ctx: InsertStatementContext) {
        this.popStmt();
    }
}
