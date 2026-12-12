/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#import <EditorLib/DEPatchLibraryMain.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortModel.h>
#import <Utils/DPair.h>

/// Makes it easier, and more readable to create multiline strings
#define MultilineSQLQueryString(...) [[NSString alloc] initWithCString:#__VA_ARGS__ encoding:NSUTF8StringEncoding]


/**
 * Generates an SQL query for patches that can be connected to the selected input port
 *
 * The query uses the prototype from the selected patch and its selected input port, to narrow down the query results
 * For example, if the input port on an Option Picker (whose prototype would be 'builtin.multiplexer') is currently selected, the SQL query will return patches that
 * are typically the output in such a scenario
 *
 * As an extra layer of accuracy, the query will also use the variant type of the selected patch.
 * For example, if the Option Picker is an 'IMAGE" variant, the query will look for other cases where other Image Option Pickers were used
 *
 * NOTE: If using the variant type in the query doesn't produce any results, a fallback query is used that ignores this variant type
 *
 * @param tableName The name of the table that will be queried
 * @param selectedPatchInstance The currently selected patch by which the query will depend on, if one is selected. This cannot be nil
 * @param selectedPort The currently selected input port
 *
 * @return a SQL query as a string. For example, this string would look like "select * from <table_name> where <conditions.....>"
 */
NSString *createSQLQueryForInputOnTableWithName(NSString *tableName,
                                                DEPatchInstance *selectedPatchInstance,
                                                DEPortModel *selectedPort);

/**
 * Generates an SQL query for patches that can be connected to the selected output port
 *
 * The query uses the prototype from the selected patch and its selected output port, to narrow down the query results
 * For example, if the output port on a Transition (whose prototype would be 'builtin.transition')  patch is currently selected, the SQL query will return patches that
 * are typically the input in such a scenario
 *
 * As an extra layer of accuracy, the query will also use the variant type of the selected patch.
 * For example, if the Transition is a 'COLOR" variant, the query will look for other cases where other COLOR Transition patches were used
 *
 * NOTE: If using the variant type in the query doesn't produce any results, a fallback query is used that ignores this variant type
 *
 * @param tableName The name of the table that will be queried
 * @param selectedPatchInstance The currently selected patch by which the query will depend on, if one is selected. This cannot be nil
 * @param selectedPort The currently selected output port
 *
 * @return a SQL query as a string. For example, this string would look like "select * from <table_name> where <conditions.....>"
 */
NSString *createSQLQueryForOutputOnTableWithName(NSString *tableName,
                                                 DEPatchInstance *selectedPatchInstance,
                                                 DEPortModel *selectedPort);

/**
 * Generates an SQL query for patches that can be connected to the currently selected patch
 *
 * The query uses the prototype from the selected patch and its selected output port, to narrow down the query results
 * For example, if the output port on an Interaction patch (whose prototype would be 'builtin.layer.interaction')  patch is currently selected, the SQL query will return patches that
 * are typically the input in such a scenario
 *
 * As an extra layer of accuracy, the query will also use the variant type of the selected patch.
 * For example, if the Interaction is a 'PROGRESS" variant, the query will look for other cases where other PROGRESS Interaction patches were used
 *
 * NOTE: If using the variant type in the query doesn't produce any results, a fallback query is used that ignores this variant type
 *
 * @param tableName The name of the table that will be queried
 * @param selectedPatchInstance The currently selected patch by which the query will depend on, if one is selected. This cannot be nil
 *
 * @return a SQL query as a string. For example, this string would look like "select * from <table_name> where <conditions.....>"
 */
NSString *createSQLQueryForPatchOnTableWithName(NSString *tableName, DEPatchInstance *selectedPatchInstance);

/**
 * Generates an SQL query used to find the best pair of ports between a selected patch instance and a recently selected/inserted patch main
 *
 * Use this query to simultaneously find the best output and input port and override the DEInsertionModel+Mutations with those ports.
 * Also, this function assumes there were no ports selected on the patch instance. Therefore, the results will find input ports on the selected/inserted patch main
 *
 * The resulting query looks through the type, subtype and tag on all the output ports on the DEPatchInstance and generates an SQL query
 * for similar connections.
 *
 * As an extra layer of accuracy, the query will also use the variant type of the selected patch.
 * For example, if the Option Picker is an 'IMAGE" variant, the query will look for other cases where other Image Option Pickers were used
 *
 * NOTE: If using the variant type in the query doesn't produce any results, a fallback query is used that ignores this variant type
 *
 * @param selectedOutputPatchInstance The currently selected patch by which the query will depend on
 * @param suggestedInputPatchLibrary The inserted patch main from the Patch Picker's Suggested section
 * @param tableName The name of the table that will be queried
 *
 * @return a SQL query as a string. For example, this string would look like "select * from <table_name> where <conditions.....>"
 */
NSString *createSQLQueryForBestPortConnections(DEPatchInstance *selectedOutputPatchInstance,
                                               DEPatchLibraryMain *suggestedInputPatchLibrary,
                                               NSString *tableName);

/**
 * Generates an SQL query used to find the best input port on an inserted input patch main
 * This function looks for the best input port on an inserted input patch main by using the output port on the output patch instance in its queries
 *
 * Use the selected output port and the results of this query to override the DEInsertionModel+Mutations in order to create a more intuitive DEConnectionModel
 *
 * As an extra layer of accuracy, the query will also use the variant type of the selected patch.
 * For example, if the Option Picker is an 'IMAGE" variant, the query will look for other cases where other Image Option Pickers were used
 *
 * NOTE: If using the variant type in the query doesn't produce any results, a fallback query is used that ignores this variant type
 *
 * @param selectedOutputPatchInstance The currently selected output patch by which the query will depend on
 * @param selectedOutputPort The selected output port on the patch instance
 * @param suggestedInputPatchLibrary The inserted patch main from the Patch Picker's Suggested section
 * @param tableName The name of the table that will be queried
 *
 * @return a SQL query as a string. For example, this string would look like "select * from <table_name> where <conditions.....>"
 */
NSString *createSQLQueryForBestInputPortForSelectedOutputPort(DEPatchInstance *selectedOutputPatchInstance,
                                                              DEPortModel *selectedOutputPort,
                                                              DEPatchLibraryMain *suggestedInputPatchLibrary,
                                                              NSString *tableName);

/**
 * Generates an SQL query used to find the best output port on an inserted output patch main
 * This function looks for the best output port on an inserted output patch main by using the input port on the input patch instance in its queries
 *
 * Use the selected input port and the results of this query to override the DEInsertionModel+Mutations in order to create a more intuitive DEConnectionModel
 *
 * As an extra layer of accuracy, the query will also use the variant type of the selected patch.
 * For example, if the Option Picker is an 'IMAGE" variant, the query will look for other cases where other Image Option Pickers were used
 *
 * NOTE: If using the variant type in the query doesn't produce any results, a fallback query is used that ignores this variant type
 *
 * @param selectedInputPatchInstance The currently selected input patch by which the query will depend on
 * @param selectedInputPort The selected input port on the patch instance
 * @param suggestedOutputPatchLibrary The inserted patch main from the Patch Picker's Suggested section
 * @param tableName The name of the table that will be queried
 *
 * @return a SQL query as a string. For example, this string would look like "select * from <table_name> where <conditions.....>"
 */
NSString *createSQLQueryForBestOutputPortForSelectedInputPort(DEPatchInstance *selectedInputPatchInstance,
                                                              DEPortModel *selectedInputPort,
                                                              DEPatchLibraryMain *suggestedOutputPatchLibrary,
                                                              NSString *tableName);

/**
 * Generates an SQL query for patches that can be connected to the selected input port on a non-builtin patch instance
 *
 * For example, if the patch instance was downloaded from the component store, the database likely will not contain patch connections between such patches
 * In these cases, instead of using the prototype of the patch instance, the selected port is used instead
 * The selected port's type, subtype and tag (assuming the tag's value isn't a custom value) are used to determine which patches
 * are connected to ports with the same values
 *
 * @param tableName The name of the table that will be queried
 * @param selectedPort The currently selected input port on the non-builtin patch instance
 *
 * @return a SQL query as a string. For example, this string would look like "select * from <table_name> where <conditions.....>"
 */
NSString *createSQLQueryForNonBuiltinPatchWithInputPort(NSString *tableName, DEPortModel *selectedPort);

/**
 * Generates an SQL query for patches that can be connected to the selected output port on a non-builtin patch instance
 *
 * For example, if the patch instance was downloaded from the component store, the database likely will not contain patch connections for such patches
 * In these cases, instead of using the prototype of the patch instance, the selected port is used instead
 * The selected port's type, subtype and tag (assuming the tag's value isn't a custom value) are used to determine which patches
 * are connected to ports with the same values
 *
 * @param tableName The name of the table that will be queried
 * @param selectedPort The currently selected output port on the non-builtin patch instance
 *
 * @return a SQL query as a string. For example, this string would look like "select * from <table_name> where <conditions.....>"
 */
NSString *createSQLQueryForNonBuiltinPatchWithOutputPort(NSString *tableName, DEPortModel *selectedPort);

/**
 * Generates an SQL create string used to create a new table in the database
 *
 * NOTE: This is only used for unit testing purposes within `DEPatchSuggestionsDataProviderTests` which uses an in-memory database
 * The live database file cannot be modified. Attempts to do so will return an error code
 *
 * @return a SQL create-statement as a string. For example, this string would look like "create tableName if not exists values <.....>"
 */
NSString *createDatabaseTableWithName(NSString *tableName);
