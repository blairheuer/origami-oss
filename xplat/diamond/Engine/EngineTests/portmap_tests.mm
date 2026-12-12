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

#include <iostream>
#include <set>

#import <XCTest/XCTest.h>

#include <diamond/foundation/ExecPatch.h>
#include <diamond/foundation/graph.h>
#include "../Engine/evaluator/portmap.h"
#include "../Engine/evaluator/topological_sort.h"

using namespace diamond::engine;

static Port port(ID id) {
  return Port{
      .identifier = id,
      .typeInfo = {Type::FLOAT},
  };
}

@interface PortMapTests : XCTestCase

@end

@implementation PortMapTests

- (void)testFindsSubpatchTraversal {
  /**
  Using this example to make sure that the port read map can handle
  connections on the outside of components.

                              2000

                   +---------------------------+
      1000         |                           |       3000
                   |     100          200      |
    +--------+     |  +--------+   +--------+  |     +--------+
    |O 1001  |     |  |        |   |        |  |     |        |
    |  1002 O+------O-+O      O+---+O      O+-O+-----+O 3001  |
    |        |   2001 |101  102|   |201  202| 2002   |        |
    +--------+     |  +--------+   +--------+  |     +--------+
                   |                           |
                   +---------------------------+
   */

  Patch root = {
      .subpatches =
          {
              Patch{
                  .identifier = 1000,
                  .name = "Splitter 1000",
                  .builtin = Builtin::SPLITTER,
                  .inputs = {port(1001)},
                  .outputs = {port(1002)},
              },
              Patch{
                  .identifier = 2000,
                  .name = "Group 2000",
                  .builtin = Builtin::DO_NOTHING,
                  .inputs = {port(2001)},
                  .outputs = {port(2002)},
                  .subpatches =
                      {
                          Patch{
                              .identifier = 100,
                              .name = "Split 100",
                              .builtin = Builtin::SPLITTER,
                              .inputs = {port(101)},
                              .outputs = {port(102)},
                          },
                          Patch{
                              .identifier = 200,
                              .name = "Split 200",
                              .builtin = Builtin::SPLITTER,
                              .inputs = {port(201)},
                              .outputs = {port(202)},
                          },
                      },
                  .connections =
                      {
                          Connection{
                              .fromPatch = 2000,
                              .toPatch = 100,
                              .fromPort = 2001,
                              .toPort = 101,
                          },
                          Connection{
                              .fromPatch = 100,
                              .toPatch = 200,
                              .fromPort = 102,
                              .toPort = 201,
                          },
                          Connection{
                              .fromPatch = 200,
                              .toPatch = 2000,
                              .fromPort = 202,
                              .toPort = 2002,
                          },
                      }},
              Patch{
                  .identifier = 3000,
                  .name = "Splitter 3000",
                  .builtin = Builtin::SPLITTER,
                  .inputs = {port(3001)},
                  .outputs = {port(3002)},
              },
          },
      .connections = {
          {
              .fromPatch = 1000,
              .toPatch = 2000,
              .fromPort = 1002,
              .toPort = 2001,
          },
          {
              .fromPatch = 2000,
              .toPatch = 3000,
              .fromPort = 2002,
              .toPort = 3001,
          },
      }};

  std::vector<ID> expectedSortOuter = {1000, 2000, 3000};

  std::vector<PatchID> seedsOuter = {3000};
  auto outerBackwardsEdges = std::make_shared<BackwardsEdges>();
  std::vector<ID> actualSortOuter = topologicalSortDFSIncomingConsumers(
      seedsOuter, root, outerBackwardsEdges);
  XCTAssertEqual(actualSortOuter, expectedSortOuter);

  const auto container = std::make_shared<const Patch>(root);
  auto rootExecPatch = ExecPatch(root);
  const auto portMap =
      std::make_shared<const PortMap>(createPortMap(rootExecPatch));
  const auto backwardsEdges = std::make_shared<const BackwardsEdges>();
  recordReadsAndWritesFromPorts(*(container.get()), backwardsEdges, portMap);

  XCTAssertFalse(portMap->at(1001)->rawReadsFrom());
  XCTAssertEqual(portMap->at(1002), portMap->at(2001)->rawReadsFrom());
  XCTAssertEqual(portMap->at(2002), portMap->at(3001)->rawReadsFrom());
}

- (void)testHasTrivialLookups {
  Patch root = {
      .subpatches = {
          Patch{
              .identifier = 1000,
              .name = "Splitter 1000",
              .builtin = Builtin::SPLITTER,
              .inputs = {port(1001)},
              .outputs = {port(1002)},
          },
      }};

  const auto container = std::make_shared<const Patch>(root);
  auto rootExecPatch = ExecPatch(root);
  const auto portMap =
      std::make_shared<const PortMap>(createPortMap(rootExecPatch));
  const auto backwardsEdges = std::make_shared<const BackwardsEdges>();
  recordReadsAndWritesFromPorts(*(container.get()), backwardsEdges, portMap);
  XCTAssertFalse(portMap->at(1001)->rawReadsFrom());
}

- (void)testMissingConnectionDoesNotBreakEverything {
  Patch root = {
      .subpatches =
          {
              Patch{
                  .identifier = 2000,
                  .name = "Splitter 2000",
                  .builtin = Builtin::SPLITTER,
                  .inputs = {port(2001)},
                  .outputs = {port(2002)},
              },
              Patch{
                  .identifier = 3000,
                  .name = "Splitter 3000",
                  .builtin = Builtin::SPLITTER,
                  .inputs = {port(3001)},
                  .outputs = {port(3002)},
              },
          },
      .connections = {
          {
              // Missing from
              .fromPatch = 1000,
              .toPatch = 2000,
              .fromPort = 1002,
              .toPort = 2001,
          },
          {
              .fromPatch = 2000,
              .toPatch = 3000,
              .fromPort = 2002,
              .toPort = 3001,
          },
          {
              // Missing to
              .fromPatch = 3000,
              .toPatch = 4000,
              .fromPort = 3002,
              .toPort = 4001,
          },
      }};

  const auto container = std::make_shared<const Patch>(root);
  auto rootExecPatch = ExecPatch(root);
  const auto portMap =
      std::make_shared<const PortMap>(createPortMap(rootExecPatch));
  const auto backwardsEdges = std::make_shared<const BackwardsEdges>();
  recordReadsAndWritesFromPorts(*(container.get()), backwardsEdges, portMap);
  XCTAssertTrue(portMap->at(2001)->rawReadsFrom() == NULL);
  XCTAssertTrue(portMap->at(3001)->rawReadsFrom() != NULL);
  XCTAssertEqual(portMap->at(3001)->rawReadsFrom()->identifier(), 2002);
}

@end
