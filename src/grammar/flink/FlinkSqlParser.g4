// $antlr-format alignTrailingComments true, columnLimit 150, minEmptyLines 1, maxEmptyLinesToKeep 1, reflowComments false, useTab false
// $antlr-format allowShortRulesOnASingleLine false, allowShortBlocksOnASingleLine true, alignSemicolons hanging, alignColons hanging
// $antlr-format spaceBeforeAssignmentOperators false, keepEmptyLinesAtTheStartOfBlocks true

parser grammar FlinkSqlParser;

options {
    tokenVocab=FlinkSqlLexer;
    caseInsensitive= true;
    superClass=SQLParserBase;
}

@header {
import { SQLParserBase } from '../SQLParserBase';
}

program
    : singleStatement* EOF
    ;

singleStatement
    : sqlStatement SEMICOLON?
    | SEMICOLON
    ;

sqlStatement
    : ddlStatement
    | dmlStatement
    | describeStatement
    | explainStatement
    | useStatement
    | showStatement
    | loadStatement
    | unloadStatement
    | setStatement
    | resetStatement
    | jarStatement
    | planStatement
    | jobStatement
    | callStatement
    | analyzeStatement
    | KW_BEGIN KW_STATEMENT KW_SET
    | KW_END
    | dtAddStatement
    ;

ddlStatement
    : createTable
    | createDatabase
    | createView
    | createFunction
    | createCatalog
    | createMaterializedTable
    | createModel
    | alterTable
    | alterCatalog
    | alterView
    | alterDatabase
    | alterFunction
    | alterMaterializedTable
    | alterModel
    | dropCatalog
    | dropTable
    | dropDatabase
    | dropView
    | dropFunction
    | dropMaterializedTable
    | dropModel
    | truncateTable
    ;

dmlStatement
    : KW_EXECUTE? queryStatement
    | insertStatement
    ;

// some statement
describeStatement
    : (KW_DESCRIBE | KW_DESC) (
        KW_CATALOG KW_EXTENDED? catalogPath
        | KW_DATABASE KW_EXTENDED? databasePath
        | KW_FUNCTION KW_EXTENDED? functionName
        | KW_JOB STRING_LITERAL
        | KW_MODEL KW_EXTENDED? modelPath
        | KW_EXTENDED? tablePath
    )
    ;

explainStatement
    : KW_EXPLAIN (explainDetails | KW_PLAN KW_FOR)? (dmlStatement | createTableAsSelect)
    ;

explainDetails
    : explainDetail (COMMA explainDetail)*
    ;

explainDetail
    : KW_CHANGELOG_MODE
    | KW_JSON_EXECUTION_PLAN
    | KW_ESTIMATED_COST
    | KW_PLAN_ADVICE
    ;

useStatement
    : KW_USE KW_CATALOG catalogPath
    | KW_USE databasePath
    | useModuleStatement
    ;

useModuleStatement
    : KW_USE KW_MODULES uid (COMMA uid)*
    ;

showStatement
    : KW_SHOW (KW_JARS | KW_JOBS)
    | KW_SHOW KW_CATALOGS showLikeWithIlike?
    | KW_SHOW KW_DATABASES ((KW_FROM | KW_IN) catalogPath)? showLikeWithIlike?
    | KW_SHOW KW_CURRENT (KW_CATALOG | KW_DATABASE)
    | KW_SHOW KW_TABLES showDatabaseScope? likePredicate?
    | KW_SHOW (KW_VIEWS | KW_MATERIALIZED KW_TABLES | KW_MODELS) showDatabaseScope? showLike?
    | KW_SHOW KW_COLUMNS (KW_FROM | KW_IN) (viewPath | tablePath) likePredicate?
    | KW_SHOW KW_CREATE (
        KW_TABLE tablePath
        | KW_VIEW viewPath
        | KW_CATALOG catalogPath
        | KW_MATERIALIZED KW_TABLE tablePath
        | KW_MODEL modelPath
    )
    | KW_SHOW KW_USER? KW_FUNCTIONS showDatabaseScope? showLikeWithIlike?
    | KW_SHOW KW_PROCEDURES showDatabaseScope? showLikeWithIlike?
    | KW_SHOW KW_PARTITIONS tablePath partitionSpec?
    | KW_SHOW KW_FULL? KW_MODULES
    ;

showDatabaseScope
    : (KW_FROM | KW_IN) databasePath
    ;

showLike
    : KW_NOT? KW_LIKE STRING_LITERAL
    ;

showLikeWithIlike
    : KW_NOT? (KW_LIKE | KW_ILIKE) STRING_LITERAL
    ;

planStatement
    : KW_EXECUTE KW_PLAN STRING_LITERAL
    | KW_COMPILE (KW_PLAN STRING_LITERAL ifNotExists? | KW_AND KW_EXECUTE KW_PLAN STRING_LITERAL) KW_FOR (
        insertSimpleStatement
        | insertMulStatement
    )
    ;

jobStatement
    : KW_STOP KW_JOB STRING_LITERAL (KW_WITH KW_SAVEPOINT (KW_WITH KW_DRAIN)?)?
    ;

callStatement
    : KW_CALL functionName LR_BRACKET (
        (identifier DOUBLE_RIGHT_ARROW)? expression (
            COMMA (identifier DOUBLE_RIGHT_ARROW)? expression
        )*
    )? RR_BRACKET
    ;

analyzeStatement
    : KW_ANALYZE KW_TABLE tablePath (
        KW_PARTITION LR_BRACKET partitionField (COMMA partitionField)* RR_BRACKET
    )? KW_COMPUTE KW_STATISTICS (KW_FOR (KW_COLUMNS identifierSeq | KW_ALL KW_COLUMNS))?
    ;

partitionSpec
    : KW_PARTITION LR_BRACKET partitionValue (COMMA partitionValue)* RR_BRACKET
    ;

partitionField
    : partitionValue
    | identifier
    ;

partitionValue
    : identifier EQUAL_SYMBOL (
        constant
        | (KW_DATE | KW_TIME | KW_DATETIME | KW_TIMESTAMP (KW_WITH KW_LOCAL KW_TIME KW_ZONE)?) STRING_LITERAL
    )
    ;

loadStatement
    : KW_LOAD KW_MODULE uid (KW_WITH tablePropertyList)?
    ;

unloadStatement
    : KW_UNLOAD KW_MODULE uid
    ;

setStatement
    : KW_SET (tableProperty)?
    ;

resetStatement
    : KW_RESET tablePropertyKey?
    ;

jarStatement
    : (KW_ADD | KW_REMOVE) KW_JAR STRING_LITERAL
    ;

// 数栈平台自研的添加文件语法
dtAddStatement
    : KW_ADD KW_JAR KW_WITH dtFilePath (KW_AS uid)?
    | KW_ADD KW_FILE KW_WITH dtFilePath (KW_AS uid)? (KW_RENAME uid)?
    | KW_ADD (
        KW_PYTHON_FILES
        | KW_PYTHON_REQUIREMENTS
        | KW_PYTHON_DEPENDENCIES
        | KW_PYTHON_JAR
        | KW_PYTHON_ARCHIVES
    ) KW_WITH dtFilePath KW_RENAME uid
    | KW_ADD KW_PYTHON_PARAMETER dtFilePath
    | KW_ADD KW_ENGINE KW_FILE KW_WITH dtFilePath KW_RENAME uid KW_KEY uid
    | KW_ADD KW_CONFIG KW_FILE KW_WITH dtFilePath KW_FOR uid KW_AS uid
    ;

dtFilePath
    : (SLASH_SIGN? uid)+
    ;

// Create statements

createTable
    : (simpleCreateTable | createTableAsSelect)
    ;

simpleCreateTable
    : KW_CREATE KW_TEMPORARY? KW_TABLE ifNotExists? tablePathCreate tableSchema? (
        KW_COMMENT comment=STRING_LITERAL
    )? distributionClause? partitionedByClause? withOption? likeDefinition?
    ;

createTableAsSelect
    : (KW_CREATE (KW_OR KW_REPLACE)? | KW_REPLACE) KW_TEMPORARY? KW_TABLE ifNotExists? tablePathCreate (
        tableSchema
        | LR_BRACKET uid (COMMA uid)* RR_BRACKET
    )? (KW_COMMENT comment=STRING_LITERAL)? distributionClause? partitionedByClause? withOption? KW_AS queryStatement
    ;

tableSchema
    : LR_BRACKET (
        watermarkDefinition (COMMA tableSchemaItem)*
        | tableSchemaItem (COMMA tableSchemaItem)* (
            COMMA watermarkDefinition (COMMA tableSchemaItem)*
        )?
    ) (COMMA selfDefinitionClause)? RR_BRACKET
    ;

tableSchemaItem
    : columnOptionDefinition
    | tableConstraint
    ;

distributionClause
    : KW_DISTRIBUTED distribution
    ;

distribution
    : KW_BY (KW_HASH | KW_RANGE)? identifierList bucketCount?
    | bucketCount
    ;

bucketCount
    : KW_INTO DIG_LITERAL KW_BUCKETS
    ;

partitionedByClause
    : KW_PARTITIONED KW_BY LR_BRACKET transform (COMMA transform)* RR_BRACKET
    ;

columnOptionDefinition
    : physicalColumnDefinition
    | metadataColumnDefinition
    | computedColumnDefinition
    ;

physicalColumnDefinition
    : columnNameCreate columnType (KW_NOT? KW_NULL)? columnConstraint? (
        KW_COMMENT comment=STRING_LITERAL
    )?
    ;

columnNameCreate
    : uid
    | expression
    ;

emptyColumn
    :
    ;

columnName
    : uidAllowEmpty
    | {this.shouldMatchEmpty()}? emptyColumn
    ;

columnNamePath
    : uid
    ;

columnNamePathAllowEmpty
    : uidAllowEmpty
    | {this.shouldMatchEmpty()}? emptyColumn
    ;

columnNameList
    : LR_BRACKET columnName (COMMA columnName)* RR_BRACKET
    ;

columnType
    : colType=(KW_DATE | KW_BOOLEAN | KW_NULL | KW_VARIANT)
    | colType=(
        KW_CHAR
        | KW_VARCHAR
        | KW_STRING
        | KW_BINARY
        | KW_VARBINARY
        | KW_BYTES
        | KW_TINYINT
        | KW_SMALLINT
        | KW_INT
        | KW_INTEGER
        | KW_BIGINT
        | KW_TIMESTAMP_LTZ
        | KW_DATETIME
    ) lengthOneDimension?
    | colType=KW_TIME lengthOneDimension? (KW_WITHOUT KW_TIME KW_ZONE)?
    | colType=KW_TIMESTAMP lengthOneDimension? ((KW_WITHOUT | KW_WITH) KW_LOCAL? KW_TIME KW_ZONE)?
    | colType=(KW_DECIMAL | KW_DEC | KW_NUMERIC | KW_FLOAT) lengthTwoOptionalDimension?
    | colType=KW_DOUBLE (KW_PRECISION | lengthTwoOptionalDimension)?
    | colType=(KW_ARRAY | KW_MULTISET) lengthOneTypeDimension?
    | colType=KW_MAP mapTypeDimension?
    | colType=KW_ROW rowTypeDimension?
    | colType=KW_RAW lengthTwoStringDimension?
    | colType=KW_STRUCTURED LESS_SYMBOL STRING_LITERAL (COMMA rowTypeField (COMMA rowTypeField)*)? GREATER_SYMBOL
    | uid
    | columnType (KW_NOT? KW_NULL)? (KW_ARRAY | KW_MULTISET)
    ;

lengthOneDimension
    : LR_BRACKET decimalLiteral RR_BRACKET
    ;

lengthTwoOptionalDimension
    : LR_BRACKET decimalLiteral (COMMA decimalLiteral)? RR_BRACKET
    ;

lengthTwoStringDimension
    : LR_BRACKET stringLiteral (COMMA stringLiteral)? RR_BRACKET
    ;

lengthOneTypeDimension
    : LESS_SYMBOL nullableColumnType GREATER_SYMBOL
    ;

mapTypeDimension
    : LESS_SYMBOL nullableColumnType COMMA nullableColumnType GREATER_SYMBOL
    ;

rowTypeDimension
    : LESS_SYMBOL (rowTypeField (COMMA rowTypeField)*)? GREATER_SYMBOL
    | LR_BRACKET (rowTypeField (COMMA rowTypeField)*)? RR_BRACKET
    ;

rowTypeField
    : identifier nullableColumnType STRING_LITERAL?
    ;

nullableColumnType
    : columnType (KW_NOT? KW_NULL)?
    ;

columnConstraint
    : (KW_CONSTRAINT constraintName)? (KW_PRIMARY KW_KEY | KW_UNIQUE) (KW_NOT? KW_ENFORCED)?
    ;

metadataColumnDefinition
    : columnNameCreate columnType (KW_NOT? KW_NULL)? KW_METADATA (KW_FROM STRING_LITERAL)? KW_VIRTUAL? (
        KW_COMMENT comment=STRING_LITERAL
    )?
    ;

computedColumnDefinition
    : columnNameCreate KW_AS expression (KW_COMMENT comment=STRING_LITERAL)?
    ;

// 计算表达式
watermarkDefinition
    : KW_WATERMARK KW_FOR columnName KW_AS expression
    ;

tableConstraint
    : (KW_CONSTRAINT constraintName)? (KW_PRIMARY KW_KEY | KW_UNIQUE) columnNameList (
        KW_NOT? KW_ENFORCED
    )?
    ;

constraintName
    : identifier
    ;

selfDefinitionClause // 数栈自定义语句 ‘PERIOD KW_FOR SYSTEM_TIME’
    : KW_PERIOD KW_FOR KW_SYSTEM_TIME
    ;

transform
    : columnName                                                         # identityTransform
    | LR_BRACKET transformArgument (COMMA transformArgument)* RR_BRACKET # applyTransform
    ;

transformArgument
    : qualifiedName
    | constant
    ;

likeDefinition
    : KW_LIKE tablePath (LR_BRACKET likeOption* RR_BRACKET)?
    ;

likeOption
    : ((KW_INCLUDING | KW_EXCLUDING) (KW_ALL | KW_CONSTRAINTS | KW_PARTITIONS | KW_DISTRIBUTION))
    | (
        (KW_INCLUDING | KW_EXCLUDING | KW_OVERWRITING) (
            KW_GENERATED
            | KW_METADATA
            | KW_OPTIONS
            | KW_WATERMARKS
        )
    )
    ;

createCatalog
    : KW_CREATE KW_CATALOG ifNotExists? catalogPathCreate (KW_COMMENT STRING_LITERAL)? withOption?
    ;

createDatabase
    : KW_CREATE KW_DATABASE ifNotExists? databasePathCreate (KW_COMMENT comment=STRING_LITERAL)? withOption?
    ;

createView
    : KW_CREATE KW_TEMPORARY? KW_VIEW ifNotExists? viewPathCreate columnNameList? (
        KW_COMMENT comment=STRING_LITERAL
    )? KW_AS queryStatement
    ;

createFunction
    : KW_CREATE (KW_TEMPORARY | KW_TEMPORARY KW_SYSTEM)? KW_FUNCTION ifNotExists? functionNameCreate KW_AS identifier (
        KW_LANGUAGE (KW_PYTHON | KW_SQL)
        | (KW_LANGUAGE (KW_JAVA | KW_SCALA))? usingClause?
    ) (KW_WITH sqlPropertyList)?
    ;

usingClause
    : KW_USING KW_JAR STRING_LITERAL (COMMA KW_JAR STRING_LITERAL)*
    ;

createMaterializedTable
    : KW_CREATE KW_MATERIALIZED KW_TABLE tablePathCreate (LR_BRACKET tableConstraint RR_BRACKET)? (
        KW_COMMENT comment=STRING_LITERAL
    )? distributionClause? partitionedByClause? (KW_WITH sqlPropertyList)? freshnessClause? refreshModeClause? KW_AS queryStatement
    ;

freshnessClause
    : KW_FRESHNESS EQUAL_SYMBOL KW_INTERVAL (multiUnitsInterval | unitToUnitInterval)
    ;

refreshModeClause
    : KW_REFRESH_MODE EQUAL_SYMBOL (KW_FULL | KW_CONTINUOUS)
    ;

createModel
    : KW_CREATE KW_TEMPORARY? KW_MODEL ifNotExists? modelPath (KW_INPUT modelColumns)? (
        KW_OUTPUT modelColumns
    )? (KW_COMMENT STRING_LITERAL)? (KW_WITH sqlPropertyList)? (KW_AS queryStatement)?
    ;

modelColumns
    : LR_BRACKET columnOptionDefinition (COMMA columnOptionDefinition)* RR_BRACKET
    ;

// Alter statements
alterTable
    : KW_ALTER KW_TABLE ifExists? tablePath (
        renameDefinition
        | setKeyValueDefinition
        | addConstraint
        | dropConstraint
        | addUnique
        | alterDistribution
        | KW_RESET sqlPropertyKeys
        | KW_DROP (KW_PRIMARY KW_KEY | KW_WATERMARK)
        | (KW_ADD | KW_MODIFY) (
            alterTableColumn
            | LR_BRACKET alterTableColumn (COMMA alterTableColumn)* RR_BRACKET
        )
        | KW_DROP (uid | LR_BRACKET uid (COMMA uid)* RR_BRACKET)
        | KW_ADD ifNotExists? (partitionSpec withOption?)+
        | KW_DROP ifExists? partitionSpec (COMMA partitionSpec)*
        | partitionSpec setKeyValueDefinition
    )
    ;

alterTableColumn
    : columnOptionDefinition (KW_FIRST | KW_AFTER uid)?
    | watermarkDefinition
    | tableConstraint
    ;

alterDistribution
    : (KW_ADD | KW_MODIFY) KW_DISTRIBUTION distribution
    | KW_DROP KW_DISTRIBUTION
    ;

renameDefinition
    : KW_RENAME uid? KW_TO uid
    ;

setKeyValueDefinition
    : KW_SET tablePropertyList
    ;

addConstraint
    : KW_ADD KW_CONSTRAINT constraintName KW_PRIMARY KW_KEY columnNameList (KW_NOT KW_ENFORCED)?
    ;

dropConstraint
    : KW_DROP KW_CONSTRAINT constraintName
    ;

addUnique
    : KW_ADD KW_UNIQUE columnNameList
    ;

alterView
    : KW_ALTER KW_VIEW viewPath (renameDefinition | KW_AS queryStatement)
    ;

alterDatabase
    : KW_ALTER KW_DATABASE databasePath setKeyValueDefinition
    ;

alterCatalog
    : KW_ALTER KW_CATALOG catalogPath (
        KW_SET sqlPropertyList
        | KW_RESET sqlPropertyKeys
        | KW_COMMENT STRING_LITERAL
    )
    ;

alterFunction
    : KW_ALTER (KW_TEMPORARY | KW_TEMPORARY KW_SYSTEM)? KW_FUNCTION ifExists? functionName KW_AS identifier (
        KW_LANGUAGE (KW_JAVA | KW_SCALA | KW_PYTHON)
    )? // TODO
    ;

alterMaterializedTable
    : KW_ALTER KW_MATERIALIZED KW_TABLE tablePath (
        KW_SUSPEND
        | KW_RESUME (KW_WITH sqlPropertyList)?
        | KW_REFRESH partitionSpec?
        | KW_SET (freshnessClause | refreshModeClause | sqlPropertyList)
        | KW_RESET sqlPropertyKeys
        | KW_AS queryStatement
        | alterDistribution
    )
    ;

alterModel
    : KW_ALTER KW_MODEL ifExists? modelPath (
        KW_RENAME KW_TO modelPath
        | KW_SET sqlPropertyList
        | KW_RESET sqlPropertyKeys
    )
    ;

// Drop statements

dropCatalog
    : KW_DROP KW_CATALOG ifExists? catalogPath
    ;

dropTable
    : KW_DROP KW_TEMPORARY? KW_TABLE ifExists? tablePath
    ;

dropDatabase
    : KW_DROP KW_DATABASE ifExists? databasePath dropType=(KW_RESTRICT | KW_CASCADE)?
    ;

dropView
    : KW_DROP KW_TEMPORARY? KW_VIEW ifExists? viewPath
    ;

dropFunction
    : KW_DROP (KW_TEMPORARY | KW_TEMPORARY KW_SYSTEM)? KW_FUNCTION ifExists? functionName
    ;

dropMaterializedTable
    : KW_DROP KW_MATERIALIZED KW_TABLE ifExists? tablePath
    ;

dropModel
    : KW_DROP KW_TEMPORARY? KW_MODEL ifExists? modelPath
    ;

truncateTable
    : KW_TRUNCATE KW_TABLE tablePath
    ;

// Insert statements

insertStatement
    : (KW_EXECUTE? insertSimpleStatement)
    | insertMulStatementCompatibility
    | (KW_EXECUTE? insertMulStatement)
    ;

insertSimpleStatement
    : (KW_INSERT (KW_INTO | KW_OVERWRITE) | KW_UPSERT KW_INTO) tablePath insertExtendedColumns? (
        KW_PARTITION tablePropertyList
    )? columnNameList? (queryStatement | valuesDefinition)
    ;

insertExtendedColumns
    : KW_EXTEND? LR_BRACKET insertExtendedColumn (COMMA insertExtendedColumn)* RR_BRACKET
    ;

insertExtendedColumn
    : uid nullableColumnType
    ;

valuesDefinition
    : KW_VALUES valuesRowDefinition (COMMA valuesRowDefinition)*
    ;

valuesRowDefinition
    : LR_BRACKET valueDefinition (COMMA valueDefinition)* RR_BRACKET
    ;

valueDefinition
    : constant
    | functionCallExpression
    ;

insertMulStatementCompatibility
    : KW_BEGIN KW_STATEMENT KW_SET SEMICOLON (insertSimpleStatement SEMICOLON)+ KW_END
    ;

insertMulStatement
    : KW_STATEMENT KW_SET KW_BEGIN (insertSimpleStatement SEMICOLON)+ KW_END
    ;

// Select statements

queryStatement
    : valuesClause
    | KW_TABLE tablePath orderByClause? limitClause?
    | withClause queryStatement
    | LR_BRACKET queryStatement RR_BRACKET
    | left=queryStatement operator=(KW_INTERSECT | KW_UNION | KW_EXCEPT) setQuantifier? right=queryStatement orderByClause? limitClause?
    | selectClause orderByClause? limitClause?
    | selectStatement orderByClause? limitClause?
    ;

valuesClause
    : KW_VALUES expression (COMMA expression)*
    ;

withClause
    : KW_WITH KW_RECURSIVE? withItem (COMMA withItem)*
    ;

withItem
    : identifier (LR_BRACKET columnName (COMMA columnName)* RR_BRACKET)? KW_AS LR_BRACKET queryStatement RR_BRACKET
    ;

selectStatement
    : selectClause fromClause? whereClause? groupByClause? havingClause? windowClause? (
        KW_QUALIFY booleanExpression
    )?
    ;

selectClause
    : KW_SELECT setQuantifier? selectList
    ;

selectList
    : columnProjectItem (COMMA columnProjectItem)*
    ;

columnProjectItem
    : selectWindowItemColumnName
    | selectLiteralColumnName (columnAlias | KW_AS? expression)?
    | tableAllColumns columnAlias?
    | selectExpressionColumnName (columnAlias | KW_AS? columnName)?
    | {this.shouldMatchEmpty()}? emptyColumn
    ;

selectWindowItemColumnName
    : overWindowItem
    ;

selectExpressionColumnName
    : expression
    ;

selectLiteralColumnName
    : columnName
    ;

columnAlias
    : KW_AS? alias=identifier
    ;

projectItemDefinition
    : overWindowItem
    | expression (KW_AS? columnName)?
    | columnName (KW_AS? expression)?
    ;

tableAllColumns
    : (identifier (DOT identifier)* DOT)? ASTERISK_SIGN
    ;

overWindowItem
    : primaryExpression KW_OVER windowSpec KW_AS alias=identifier
    | primaryExpression KW_OVER errorCapturingIdentifier KW_AS alias=identifier
    ;

fromClause
    : KW_FROM tableExpression
    ;

tableExpression
    : tableReference (COMMA tableReference)*
    | tableExpression KW_NATURAL? (KW_LEFT | KW_RIGHT | KW_FULL | KW_INNER)? KW_OUTER? KW_JOIN tableExpression joinCondition?
    | tableExpression KW_CROSS KW_JOIN tableExpression
    | inlineDataValueClause
    ;

tableReference
    : tablePrimary (tableAlias? matchRecognizeClause)? tableAlias?
    ;

tablePrimary
    : windowTVFClause
    | atomFunctionTable
    | KW_TABLE? tablePath systemTimePeriod?
    | viewPath systemTimePeriod?
    | atomExpressionTable
    ;

atomFunctionTable
    : KW_LATERAL? KW_TABLE LR_BRACKET KW_SPECIFIC? tableFunctionCall RR_BRACKET
    | tableFunctionCall
    ;

tableFunctionCall
    : modelInference
    | vectorSearch
    // 内置表函数必须匹配参数规则，限定名仍可引用同名的自定义函数
    | {this.tokenStream.LA(2) === FlinkSqlParser.DOT ||
        (this.tokenStream.LA(1) !== FlinkSqlParser.KW_ML_PREDICT &&
         this.tokenStream.LA(1) !== FlinkSqlParser.KW_VECTOR_SEARCH)}? functionNameWithParams LR_BRACKET (
        tableFunctionArgument (COMMA tableFunctionArgument)*
    )? RR_BRACKET
    ;

tableFunctionArgument
    : (identifier DOUBLE_RIGHT_ARROW)? (
        tableArgument
        | KW_MODEL modelPath
        | descriptorArgument
        | KW_DEFAULT
        | functionParam
    )
    ;

modelInference
    : KW_ML_PREDICT LR_BRACKET (
        (KW_INPUT DOUBLE_RIGHT_ARROW)? tableArgument COMMA (KW_MODEL DOUBLE_RIGHT_ARROW)? KW_MODEL modelPath (
            COMMA (KW_ARGS DOUBLE_RIGHT_ARROW)? descriptorArgument
        )? (COMMA (KW_CONFIG DOUBLE_RIGHT_ARROW)? tvfConfig)?
        | modelNamedArgument COMMA modelNamedArgument (
            COMMA modelNamedArgument (COMMA modelNamedArgument)?
        )?
    ) RR_BRACKET
    ;

modelNamedArgument
    : KW_INPUT DOUBLE_RIGHT_ARROW tableArgument
    | KW_MODEL DOUBLE_RIGHT_ARROW KW_MODEL modelPath
    | KW_ARGS DOUBLE_RIGHT_ARROW descriptorArgument
    | KW_CONFIG DOUBLE_RIGHT_ARROW tvfConfig
    ;

vectorSearch
    : KW_VECTOR_SEARCH LR_BRACKET (
        (KW_SEARCH_TABLE DOUBLE_RIGHT_ARROW)? tableArgument COMMA (
            KW_COLUMN_TO_SEARCH DOUBLE_RIGHT_ARROW
        )? descriptorArgument COMMA (KW_COLUMN_TO_QUERY DOUBLE_RIGHT_ARROW)? expression COMMA (
            KW_TOP_K DOUBLE_RIGHT_ARROW
        )? expression (COMMA (KW_CONFIG DOUBLE_RIGHT_ARROW)? tvfConfig)?
        | vectorNamedArgument COMMA vectorNamedArgument COMMA vectorNamedArgument COMMA vectorNamedArgument (
            COMMA vectorNamedArgument
        )?
    ) RR_BRACKET
    ;

vectorNamedArgument
    : KW_SEARCH_TABLE DOUBLE_RIGHT_ARROW tableArgument
    | KW_COLUMN_TO_QUERY DOUBLE_RIGHT_ARROW expression
    | KW_COLUMN_TO_SEARCH DOUBLE_RIGHT_ARROW descriptorArgument
    | KW_TOP_K DOUBLE_RIGHT_ARROW expression
    | KW_CONFIG DOUBLE_RIGHT_ARROW tvfConfig
    ;

tvfConfig
    : mapConstructor
    | KW_MAP LR_BRACKET (expression COMMA expression (COMMA expression COMMA expression)*)? RR_BRACKET
    | KW_DEFAULT
    ;

tableArgument
    : (KW_TABLE tablePath | KW_TABLE? LR_BRACKET queryStatement RR_BRACKET) (
        KW_PARTITION KW_BY (identifierList | identifier)
    )? (
        KW_ORDER KW_BY (
            orderItemDefinition
            | LR_BRACKET orderItemDefinition (COMMA orderItemDefinition)* RR_BRACKET
        )
    )?
    ;

descriptorArgument
    : KW_DESCRIPTOR identifierList
    ;

atomExpressionTable
    : KW_LATERAL? LR_BRACKET queryStatement RR_BRACKET
    | KW_LATERAL? KW_UNNEST LR_BRACKET expression (COMMA expression)* RR_BRACKET (
        KW_WITH KW_ORDINALITY
    )?
    ;

systemTimePeriod
    : KW_FOR KW_SYSTEM_TIME KW_AS KW_OF expression
    ;

inlineDataValueClause
    : LR_BRACKET valuesDefinition RR_BRACKET tableAlias
    ;

windowTVFClause
    : KW_TABLE LR_BRACKET windowTVFExpression RR_BRACKET
    ;

windowTVFExpression
    : windowTVFName LR_BRACKET windowTVFParam (COMMA windowTVFParam)* RR_BRACKET
    ;

windowTVFName
    : KW_TUMBLE
    | KW_HOP
    | KW_CUMULATE
    | KW_SESSION
    ;

windowTVFParam
    : KW_TABLE uid
    | columnDescriptor
    | timeIntervalExpression
    | KW_DATA DOUBLE_RIGHT_ARROW KW_TABLE uid
    | KW_TIMECOL DOUBLE_RIGHT_ARROW columnDescriptor
    | timeIntervalParamName DOUBLE_RIGHT_ARROW timeIntervalExpression
    ;

timeIntervalParamName
    : KW_DATA
    | KW_TIMECOL
    | KW_SIZE
    | KW_OFFSET
    | KW_STEP
    | KW_SLIDE
    ;

columnDescriptor
    : KW_DESCRIPTOR LR_BRACKET columnName RR_BRACKET
    ;

joinCondition
    : KW_ON (booleanExpression | columnNamePathAllowEmpty (EQUAL_SYMBOL columnNamePathAllowEmpty)?)
    | KW_USING columnNameList
    ;

whereClause
    : KW_WHERE (booleanExpression | columnNamePathAllowEmpty)
    ;

groupByClause
    : KW_GROUP KW_BY groupItemDefinition (COMMA groupItemDefinition)*
    ;

groupItemDefinition
    : columnName
    | groupWindowFunction
    | LR_BRACKET RR_BRACKET
    | LR_BRACKET expression (COMMA expression)* RR_BRACKET
    | (KW_CUBE | KW_ROLLUP) LR_BRACKET expression (COMMA expression)* RR_BRACKET
    | KW_GROUPING KW_SETS LR_BRACKET groupItemDefinition (COMMA groupItemDefinition)* RR_BRACKET
    | expression
    ;

groupWindowFunction
    : groupWindowFunctionName LR_BRACKET uid COMMA timeIntervalExpression RR_BRACKET
    ;

groupWindowFunctionName
    : KW_TUMBLE
    | KW_HOP
    | KW_SESSION
    ;

havingClause
    : KW_HAVING booleanExpression
    ;

windowClause
    : KW_WINDOW namedWindow (COMMA namedWindow)*
    ;

namedWindow
    : name=errorCapturingIdentifier KW_AS windowSpec
    ;

windowSpec
    : name=errorCapturingIdentifier? LR_BRACKET partitionByClause? orderByClause? windowFrame? RR_BRACKET
    ;

matchRecognizeClause
    : KW_MATCH_RECOGNIZE LR_BRACKET partitionByClause? orderByClause? measuresClause? outputMode? afterMatchStrategy? patternDefinition?
        patternVariablesDefinition RR_BRACKET
    ;

orderByClause
    : KW_ORDER KW_BY orderItemDefinition (COMMA orderItemDefinition)*
    ;

orderItemDefinition
    : (columnName | valueExpression) ordering=(KW_ASC | KW_DESC)? (
        KW_NULLS nullOrder=(KW_LAST | KW_FIRST)
    )?
    ;

limitClause
    : KW_LIMIT (KW_ALL | limit=expression) (KW_OFFSET expression)?
    | KW_OFFSET expression (KW_ROW | KW_ROWS)? fetchClause?
    | fetchClause
    ;

fetchClause
    : KW_FETCH (KW_FIRST | KW_NEXT) expression? (KW_ROW | KW_ROWS) KW_ONLY
    ;

partitionByClause
    : KW_PARTITION KW_BY (columnName | primaryExpression) (COMMA (columnName | primaryExpression))*
    ;

quantifiers
    : (ASTERISK_SIGN)
    | (ADD_SIGN)
    | (QUESTION_MARK_SIGN)
    | (LB_BRACKET DIG_LITERAL COMMA DIG_LITERAL RB_BRACKET)
    | (LB_BRACKET DIG_LITERAL COMMA RB_BRACKET)
    | (LB_BRACKET COMMA DIG_LITERAL RB_BRACKET)
    ;

measuresClause
    : KW_MEASURES (KW_RUNNING | KW_FINAL)? projectItemDefinition (
        COMMA (KW_RUNNING | KW_FINAL)? projectItemDefinition
    )*
    ;

patternDefinition
    : KW_PATTERN LR_BRACKET patternVariable+ RR_BRACKET withinClause?
    ;

patternVariable
    : unquotedIdentifier quantifiers?
    ;

outputMode
    : KW_ALL KW_ROWS KW_PER KW_MATCH
    | KW_ONE KW_ROW KW_PER KW_MATCH
    ;

afterMatchStrategy
    : KW_AFTER KW_MATCH KW_SKIP KW_PAST KW_LAST KW_ROW
    | KW_AFTER KW_MATCH KW_SKIP KW_TO KW_NEXT KW_ROW
    | KW_AFTER KW_MATCH KW_SKIP KW_TO KW_LAST unquotedIdentifier
    | KW_AFTER KW_MATCH KW_SKIP KW_TO KW_FIRST unquotedIdentifier
    ;

patternVariablesDefinition
    : KW_DEFINE projectItemDefinition (COMMA projectItemDefinition)*
    ;

windowFrame
    : KW_RANGE KW_BETWEEN timeIntervalExpression frameBound
    | (KW_ROWS | KW_RANGE) KW_BETWEEN frameStart KW_AND frameEnd
    | KW_ROWS KW_BETWEEN DIG_LITERAL frameBound
    ;

frameBound
    : KW_PRECEDING KW_AND KW_CURRENT KW_ROW
    ;

frameStart
    : KW_UNBOUNDED KW_PRECEDING
    | DIG_LITERAL KW_PRECEDING
    | KW_CURRENT KW_ROW
    ;

frameEnd
    : KW_CURRENT KW_ROW
    | DIG_LITERAL KW_FOLLOWING
    | KW_UNBOUNDED KW_FOLLOWING
    ;

withinClause
    : KW_WITHIN timeIntervalExpression
    ;

// expression

expression
    : booleanExpression
    ;

booleanExpression
    : KW_NOT booleanExpression                                                         # logicalNot
    | KW_EXISTS LR_BRACKET queryStatement RR_BRACKET                                   # exists
    | valueExpression predicate?                                                       # predicated
    | left=booleanExpression operator=KW_AND right=booleanExpression                   # logicalBinary
    | left=booleanExpression operator=KW_OR right=booleanExpression                    # logicalBinary
    | booleanExpression KW_IS KW_NOT? kind=(KW_TRUE | KW_FALSE | KW_UNKNOWN | KW_NULL) # logicalNested
    ;

predicate
    : KW_NOT? kind=KW_BETWEEN (KW_ASYMMETRIC | KW_SYMMETRIC)? lower=valueExpression KW_AND upper=valueExpression
    | KW_NOT? kind=KW_IN LR_BRACKET expression (COMMA expression)* RR_BRACKET
    | KW_NOT? kind=KW_IN LR_BRACKET queryStatement RR_BRACKET
    | kind=KW_EXISTS LR_BRACKET queryStatement RR_BRACKET
    | KW_NOT? kind=KW_RLIKE pattern=valueExpression
    | likePredicate
    | KW_IS KW_NOT? kind=(KW_TRUE | KW_FALSE | KW_UNKNOWN | KW_NULL)
    | KW_IS KW_NOT? kind=KW_DISTINCT KW_FROM right=valueExpression
    | KW_NOT? kind=KW_SIMILAR KW_TO right=valueExpression (KW_ESCAPE stringLiteral)?
    | KW_IS KW_JSON (KW_VALUE | KW_ARRAY | identifier)?
    ;

jsonFunctionBranch
    : KW_NULL
    | KW_EMPTY KW_ARRAY
    | KW_EMPTY uid
    | KW_TRUE
    | KW_FALSE
    | KW_UNKNOWN
    ;

likePredicate
    : KW_NOT? kind=KW_LIKE quantifier=(KW_ANY | KW_ALL) (
        LR_BRACKET RR_BRACKET
        | LR_BRACKET expression (COMMA expression)* RR_BRACKET
    )
    | KW_NOT? kind=KW_LIKE pattern=valueExpression (KW_ESCAPE stringLiteral)?
    ;

valueExpression
    : primaryExpression                                                                                        # valueExpressionDefault
    | operator=(HYPHEN_SIGN | ADD_SIGN | BIT_NOT_OP) valueExpression                                           # arithmeticUnary
    | left=valueExpression operator=(ASTERISK_SIGN | SLASH_SIGN | PERCENT_SIGN | KW_DIV) right=valueExpression # arithmeticBinary
    | left=valueExpression operator=(ADD_SIGN | HYPHEN_SIGN | DOUBLE_VERTICAL_SIGN) right=valueExpression      # arithmeticBinary
    | left=valueExpression operator=BIT_AND_OP right=valueExpression                                           # arithmeticBinary
    | left=valueExpression operator=BIT_XOR_OP right=valueExpression                                           # arithmeticBinary
    | left=valueExpression operator=BIT_OR_OP right=valueExpression                                            # arithmeticBinary
    | left=valueExpression comparisonOperator right=valueExpression                                            # comparison
    ;

functionCallExpression
    : reservedKeywordsNoParamsUsedAsFuncName
    | functionNameAndParams
    | functionNameWithParams LR_BRACKET (
        setQuantifier? functionParam (COMMA functionParam)* nullTreatment? orderByClause?
    )? RR_BRACKET nullTreatment? (KW_WITHIN KW_GROUP LR_BRACKET orderByClause RR_BRACKET)? (
        KW_FILTER LR_BRACKET whereClause RR_BRACKET
    )?
    ;

nullTreatment
    : (KW_IGNORE | KW_RESPECT) KW_NULLS
    ;

castTarget
    : columnType
    | KW_INTERVAL intervalQualifier
    ;

intervalQualifier
    : (KW_YEAR | KW_YEARS) lengthOneDimension? (KW_TO (KW_MONTH | KW_MONTHS))?
    | (KW_QUARTER | KW_QUARTERS | KW_MONTH | KW_MONTHS | KW_WEEK | KW_WEEKS) lengthOneDimension?
    | (KW_DAY | KW_DAYS) lengthOneDimension? (
        KW_TO (KW_HOUR | KW_HOURS | KW_MINUTE | KW_MINUTES | intervalSecond)
    )?
    | (KW_HOUR | KW_HOURS) lengthOneDimension? (KW_TO (KW_MINUTE | KW_MINUTES | intervalSecond))?
    | (KW_MINUTE | KW_MINUTES) lengthOneDimension? (KW_TO intervalSecond)?
    | (KW_SECOND | KW_SECONDS) lengthTwoOptionalDimension?
    ;

intervalSecond
    : (KW_SECOND | KW_SECONDS) lengthOneDimension?
    ;

primaryExpression
    : KW_CASE whenClause+ (KW_ELSE elseExpression=expression)? KW_END                          # searchedCase
    | KW_CASE value=expression whenClause+ (KW_ELSE elseExpression=expression)? KW_END         # simpleCase
    | (KW_CAST | KW_TRY_CAST | KW_SAFE_CAST) LR_BRACKET expression KW_AS castTarget RR_BRACKET # cast
    // | STRUCT LR_BRACKET (argument+=namedExpression (COMMA argument+=namedExpression)*)? RR_BRACKET             #struct
    | KW_FIRST LR_BRACKET expression (KW_IGNORE KW_NULLS)? RR_BRACKET                    # first
    | KW_LAST LR_BRACKET expression (KW_IGNORE KW_NULLS)? RR_BRACKET                     # last
    | KW_POSITION LR_BRACKET substr=valueExpression KW_IN str=valueExpression RR_BRACKET # position
    | constant                                                                           # constantDefault
    | ASTERISK_SIGN                                                                      # star
    | uid DOT ASTERISK_SIGN                                                              # star
    // | LR_BRACKET namedExpression (COMMA namedExpression)+ RR_BRACKET                                           #rowConstructor
    | LR_BRACKET queryStatement RR_BRACKET                             # subqueryExpression
    | functionCallExpression                                           # functionCall
    | KW_ARRAY LS_BRACKET (expression (COMMA expression)*)? RS_BRACKET # arrayConstructor
    | mapConstructor                                                   # mapConstructorExpression
    // | identifier '->' expression                                                               #lambda
    // | '(' identifier (',' identifier)+ ')' '->' expression                                     #lambda
    | value=primaryExpression LS_BRACKET (
        (KW_OFFSET | KW_ORDINAL | KW_SAFE_OFFSET | KW_SAFE_ORDINAL) LR_BRACKET index=valueExpression RR_BRACKET
        | index=valueExpression
    ) RS_BRACKET                       # subscript
    | columnNamePath                   # columnReference
    | dereferenceDefinition            # dereference
    | LR_BRACKET expression RR_BRACKET # parenthesizedExpression
    | KW_EXTRACT LR_BRACKET (
        field=identifier
        | timeIntervalUnit
        | KW_DAYOFWEEK
        | KW_DAYOFYEAR
        | KW_ISODOW
        | KW_ISOYEAR
        | KW_DOW
        | KW_DOY
        | KW_TIMEZONE_HOUR
        | KW_TIMEZONE_MINUTE
    ) KW_FROM source=valueExpression RR_BRACKET # extract
    // | (SUBSTR | SUBSTRING) LR_BRACKET str=valueExpression (KW_FROM | COMMA) pos=valueExpression
    //   ((KW_FOR | COMMA) len=valueExpression)? RR_BRACKET                                                   #substring
    // | TRIM LR_BRACKET trimOption=(BOTH | LEADING | TRAILING)? (trimStr=valueExpression)?
    //    KW_FROM srcStr=valueExpression RR_BRACKET                                                         #trim
    // | OVERLAY LR_BRACKET input=valueExpression PLACING replace=valueExpression
    //   KW_FROM position=valueExpression (KW_FOR length=valueExpression)? RR_BRACKET                          #overlay
    ;

mapConstructor
    : KW_MAP LS_BRACKET (expression COMMA expression (COMMA expression COMMA expression)*)? RS_BRACKET
    ;

functionNameCreate
    : uid
    ;

functionName
    : reservedKeywordsUsedAsFuncName
    | reservedKeywordsNoParamsUsedAsFuncName
    | reservedKeywordsFollowParamsUsedAsFuncName
    | uid
    ;

/**
* Built-in function name that is following with params directly without parentheses
* Reference Link:https://nightlies.apache.org/flink/flink-docs-release-1.16/zh/docs/dev/table/functions/systemfunctions/#%E6%97%B6%E9%97%B4%E5%87%BD%E6%95%B0
*/
functionNameAndParams
    : reservedKeywordsFollowParamsUsedAsFuncName STRING_LITERAL
    | timeIntervalExpression
    ;

/**
* Function name that is need to follow with parentheses and params
*/
functionNameWithParams
    : reservedKeywordsUsedAsFuncName
    | uid
    ;

functionParam
    : reservedKeywordsUsedAsFuncParam
    | timeIntervalUnit
    | timePointUnit
    | expression
    | jsonValueParams
    | jsonQueryParams
    | jsonObjectParams
    | jsonArrayParams
    ;

jsonValueParams
    : columnNamePath (uid columnType)? (
        (uid | KW_NULL | KW_DEFAULT valueExpression) KW_ON KW_EMPTY
    )? ((uid | KW_NULL | KW_DEFAULT valueExpression) KW_ON uid)?
    ;

jsonQueryParams
    : columnNamePath ((KW_WITHOUT | KW_WITH uid?) KW_ARRAY? uid)? (
        jsonFunctionBranch KW_ON KW_EMPTY
    )? (jsonFunctionBranch KW_ON uid)?
    ;

// JSON 函数只能在 JSON_OBJECT 函数中使用
jsonObjectParams
    : (
        KW_KEY? columnNamePath KW_VALUE? (
            valueExpression
            | KW_JSON LR_BRACKET (valueExpression)* RR_BRACKET
        )
    )* ((KW_NULL | uid) KW_ON KW_NULL)?
    ;

jsonArrayParams
    : valueExpression* ((KW_NULL | uid) KW_ON KW_NULL)?
    ;

dereferenceDefinition
    : uid
    ;

// base common

qualifiedName
    : identifier
    | dereferenceDefinition
    ;

timeIntervalExpression
    : KW_INTERVAL (errorCapturingMultiUnitsInterval | errorCapturingUnitToUnitInterval)?
    ;

errorCapturingMultiUnitsInterval
    : multiUnitsInterval unitToUnitInterval?
    ;

multiUnitsInterval
    : (intervalValue timeIntervalUnit)+
    ;

errorCapturingUnitToUnitInterval
    : body=unitToUnitInterval (error1=multiUnitsInterval | error2=unitToUnitInterval)?
    ;

unitToUnitInterval
    : value=intervalValue from=timeIntervalUnit KW_TO to=timeIntervalUnit
    ;

intervalValue
    : (ADD_SIGN | HYPHEN_SIGN)? (DIG_LITERAL | REAL_LITERAL)
    | STRING_LITERAL
    ;

tableAlias
    : KW_AS? alias=identifier identifierList?
    ;

errorCapturingIdentifier
    : identifier errorCapturingIdentifierExtra
    ;

errorCapturingIdentifierExtra
    : (KW_MINUS identifier)+ # errorIdent
    |                        # realIdent
    ;

identifierList
    : LR_BRACKET identifierSeq RR_BRACKET
    ;

identifierSeq
    : identifier (COMMA identifier)*
    ;

identifier
    : unquotedIdentifier  # unquotedIdentifierAlternative
    | quotedIdentifier    # quotedIdentifierAlternative
    | nonReservedKeywords # nonReservedKeywordsAlternative
    ;

unquotedIdentifier
    : DIG_LITERAL
    | ID_LITERAL
    ;

quotedIdentifier
    : STRING_LITERAL
    ;

whenClause
    : KW_WHEN condition=expression KW_THEN result=expression
    ;

catalogPath
    : identifier
    ;

catalogPathCreate
    : identifier
    ;

databasePath
    : identifier (DOT identifier)?
    ;

databasePathCreate
    : identifier (DOT identifier)?
    ;

tablePathCreate
    : identifier (DOT identifier)?
    | identifier DOT identifier (DOT identifier)?
    ;

tablePath
    : identifier (DOT identifier)?
    | identifier DOT identifier (DOT identifier)?
    ;

viewPath
    : identifier (DOT identifier)?
    | identifier DOT identifier (DOT identifier)?
    ;

viewPathCreate
    : identifier (DOT identifier)?
    | identifier DOT identifier (DOT identifier)?
    ;

modelPath
    : identifier (DOT identifier (DOT identifier)?)?
    ;

uid
    : identifier (DOT identifier)*
    ;

uidAllowEmpty
    : identifier (DOT identifier)*
    | {this.shouldMatchEmpty()}? identifier DOT emptyColumn
    ;

withOption
    : KW_WITH tablePropertyList
    ;

ifNotExists
    : KW_IF KW_NOT KW_EXISTS
    ;

ifExists
    : KW_IF KW_EXISTS
    ;

tablePropertyList
    : LR_BRACKET tableProperty (COMMA tableProperty)* RR_BRACKET
    ;

sqlPropertyList
    : LR_BRACKET (sqlProperty (COMMA sqlProperty)*)? RR_BRACKET
    ;

sqlProperty
    : STRING_LITERAL EQUAL_SYMBOL STRING_LITERAL
    ;

sqlPropertyKeys
    : LR_BRACKET (STRING_LITERAL (COMMA STRING_LITERAL)*)? RR_BRACKET
    ;

tableProperty
    : key=tablePropertyKey (EQUAL_SYMBOL? value=tablePropertyValue)?
    ;

tablePropertyKey
    : identifier
    | dereferenceDefinition
    | STRING_LITERAL
    ;

tablePropertyValue
    : DIG_LITERAL
    | REAL_LITERAL
    | booleanLiteral
    | STRING_LITERAL
    ;

logicalOperator
    : KW_AND
    | BIT_AND_OP BIT_AND_OP
    | KW_OR
    | BIT_OR_OP BIT_OR_OP
    ;

comparisonOperator
    : EQUAL_SYMBOL
    | GREATER_SYMBOL
    | LESS_SYMBOL
    | LESS_SYMBOL EQUAL_SYMBOL
    | GREATER_SYMBOL EQUAL_SYMBOL
    | LESS_SYMBOL GREATER_SYMBOL
    | EXCLAMATION_SYMBOL EQUAL_SYMBOL
    | LESS_SYMBOL EQUAL_SYMBOL GREATER_SYMBOL
    ;

bitOperator
    : LESS_SYMBOL LESS_SYMBOL
    | GREATER_SYMBOL GREATER_SYMBOL
    | BIT_AND_OP
    | BIT_XOR_OP
    | BIT_OR_OP
    ;

mathOperator
    : ASTERISK_SIGN
    | SLASH_SIGN
    | PERCENT_SIGN
    | KW_DIV
    | ADD_SIGN
    | HYPHEN_SIGN
    | DOUBLE_HYPHEN_SIGN
    ;

unaryOperator
    : EXCLAMATION_SYMBOL
    | BIT_NOT_OP
    | ADD_SIGN
    | HYPHEN_SIGN
    | KW_NOT
    ;

constant
    : timeIntervalExpression
    | timePointLiteral
    | stringLiteral               // 引号包含的字符串
    | HYPHEN_SIGN? decimalLiteral // 正/负整数
    | booleanLiteral              // 布尔值
    | REAL_LITERAL                // 小数
    | BIT_STRING
    | KW_DECIMAL STRING_LITERAL
    | KW_NOT? KW_NULL // 空 | 非空
    ;

timePointLiteral
    : timePointUnit stringLiteral
    ;

stringLiteral
    : STRING_LITERAL
    ;

decimalLiteral
    : DIG_LITERAL
    ;

booleanLiteral
    : KW_TRUE
    | KW_FALSE
    ;

setQuantifier
    : KW_DISTINCT
    | KW_ALL
    ;

timePointUnit
    : KW_YEAR
    | KW_QUARTER
    | KW_MONTH
    | KW_WEEK
    | KW_DAY
    | KW_HOUR
    | KW_MINUTE
    | KW_SECOND
    | KW_MILLISECOND
    | KW_MICROSECOND
    ;

timeIntervalUnit
    : KW_MILLENNIUM
    | KW_CENTURY
    | KW_DECADE
    | KW_YEAR
    | KW_YEARS
    | KW_QUARTER
    | KW_MONTH
    | KW_MONTHS
    | KW_WEEK
    | KW_WEEKS
    | KW_DAY
    | KW_DAYS
    | KW_HOUR
    | KW_HOURS
    | KW_MINUTE
    | KW_MINUTES
    | KW_SECOND
    | KW_SECONDS
    | KW_MILLISECOND
    | KW_MICROSECOND
    | KW_NANOSECOND
    | KW_EPOCH
    ;

reservedKeywordsUsedAsFuncParam
    : KW_ARRAY
    | KW_ALL
    | KW_BOTH
    | KW_CURRENT_TIMESTAMP
    | KW_CURRENT_DATE
    | KW_CURRENT_TIME
    | KW_LOCALTIME
    | KW_LOCALTIMESTAMP
    | KW_DISTINCT
    | KW_LEADING
    | KW_TRAILING
    | KW_VALUE
    | ASTERISK_SIGN
    ;

/**
* Built-in function name without parentheses and params
*/
reservedKeywordsNoParamsUsedAsFuncName
    : KW_LOCALTIME
    | KW_LOCALTIMESTAMP
    | KW_CURRENT_TIME
    | KW_CURRENT_DATE
    | KW_CURRENT_TIMESTAMP
    ;

reservedKeywordsFollowParamsUsedAsFuncName
    : KW_DATE
    | KW_TIME
    | KW_TIMESTAMP
    ;

reservedKeywordsUsedAsFuncName
    : KW_ABS
    | KW_ARRAY
    | KW_ARRAY_AGG
    | KW_AVG
    | KW_CARDINALITY
    | KW_CAST
    | KW_CEIL
    | KW_CEILING
    | KW_COALESCE
    | KW_COLLECT
    | KW_COUNT
    | KW_CUME_DIST
    | KW_DAYOFWEEK
    | KW_DAYOFYEAR
    | KW_DENSE_RANK
    | KW_ELEMENT
    | KW_EXP
    | KW_EXTRACT
    | KW_FIRST_VALUE
    | KW_FLOOR
    | KW_GROUPING
    | KW_HOUR
    | KW_IF
    | KW_LAG
    | KW_LAST_VALUE
    | KW_LEAD
    | KW_LEFT
    | KW_LN
    | KW_LOWER
    | KW_MAP
    | KW_MAX
    | KW_MIN
    | KW_MINUTE
    | KW_MOD
    | KW_MONTH
    | KW_NULLIF
    | KW_NTILE
    | KW_OVERLAY
    | KW_PERCENT_RANK
    | KW_PERCENTILE_CONT
    | KW_PERCENTILE_DISC
    | KW_POSITION
    | KW_POWER
    | KW_QUARTER
    | KW_ROW
    | KW_ROWS
    | KW_ROW_NUMBER
    | KW_RANK
    | KW_RIGHT
    | KW_SECOND
    | KW_STDDEV_POP
    | KW_STDDEV_SAMP
    | KW_SUBSTRING
    | KW_SUM
    | KW_TIMESTAMP_DIFF
    | KW_TRIM
    | KW_TRUNCATE
    | KW_TRY_CAST
    | KW_UPPER
    | KW_VAR_POP
    | KW_VAR_SAMP
    | KW_WEEK
    | KW_YEAR
    | KW_JSON_VALUE
    | KW_JSON_EXISTS
    | KW_JSON_QUERY
    | KW_JSON_OBJECT
    | KW_JSON_OBJECTAGG
    | KW_JSON_ARRAY
    | KW_JSON_ARRAYAGG
    ;

nonReservedKeywords
    : KW_ADD
    | KW_AFTER
    | KW_ARGS
    | KW_ASC
    | KW_BUCKETS
    | KW_CASCADE
    | KW_CATALOG
    | KW_CENTURY
    | KW_COLUMN_TO_QUERY
    | KW_COLUMN_TO_SEARCH
    | KW_COMPILE
    | KW_CONFIG
    | KW_CONSTRAINTS
    | KW_CONTINUOUS
    | KW_CUMULATE
    | KW_DATA
    | KW_DATABASE
    | KW_DAYS
    | KW_DECADE
    | KW_DESC
    | KW_DESCRIPTOR
    | KW_DISTRIBUTED
    | KW_DISTRIBUTION
    | KW_DIV
    | KW_DOW
    | KW_DOY
    | KW_DRAIN
    | KW_ENGINE
    | KW_EPOCH
    | KW_EXCLUDING
    | KW_FILE
    | KW_FINAL
    | KW_FIRST
    | KW_FRESHNESS
    | KW_GENERATED
    | KW_HASH
    | KW_HOP
    | KW_HOURS
    | KW_IGNORE
    | KW_INCLUDING
    | KW_INPUT
    | KW_ISODOW
    | KW_ISOYEAR
    | KW_JAR
    | KW_JARS
    | KW_JAVA
    | KW_JOB
    | KW_JOBS
    | KW_KEY
    | KW_LAST
    | KW_LOAD
    | KW_MAP
    | KW_MATERIALIZED
    | KW_MICROSECOND
    | KW_MILLENNIUM
    | KW_MILLISECOND
    | KW_MINUTES
    | KW_ML_PREDICT
    | KW_MODEL
    | KW_MODELS
    | KW_MONTHS
    | KW_NANOSECOND
    | KW_NULLS
    | KW_OPTIONS
    | KW_ORDINALITY
    | KW_OUTPUT
    | KW_PAST
    | KW_PLAN
    | KW_PLAN_ADVICE
    | KW_PRECEDING
    | KW_PROCEDURES
    | KW_PYTHON
    | KW_PYTHON_ARCHIVES
    | KW_PYTHON_DEPENDENCIES
    | KW_PYTHON_FILES
    | KW_PYTHON_JAR
    | KW_PYTHON_PARAMETER
    | KW_PYTHON_REQUIREMENTS
    | KW_QUARTER
    | KW_REFRESH
    | KW_REFRESH_MODE
    | KW_REMOVE
    | KW_REPLACE
    | KW_RESPECT
    | KW_RESTRICT
    | KW_RESUME
    | KW_SEARCH_TABLE
    | KW_SECONDS
    | KW_SESSION
    | KW_SETS
    | KW_SIZE
    | KW_SLIDE
    | KW_STEP
    | KW_STOP
    | KW_STRUCTURED
    | KW_SUSPEND
    | KW_TEMPORARY
    | KW_TIMECOL
    | KW_TOP_K
    | KW_TUMBLE
    | KW_UNLOAD
    | KW_VARIANT
    | KW_VECTOR_SEARCH
    | KW_VIEW
    | KW_WEEK
    | KW_YEARS
    | KW_ZONE
    ;