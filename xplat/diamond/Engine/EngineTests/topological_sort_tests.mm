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

static Port port(const ID identifier) {
  return Port{
      .identifier = identifier,
      .typeInfo = TypeInfo{Type::FLOAT},
  };
}

@interface TopologicalSortTests : XCTestCase

@end

@implementation TopologicalSortTests

- (void)testGraphIsSorted {
  Patch rootPatch = Patch{
      .subpatches =
          {
              Patch{
                  .identifier = 5,
                  .inputs =
                      {
                          port(51),
                          port(52),
                      },
              },
              Patch{
                  .identifier = 1,
                  .outputs =
                      {
                          port(11),
                      },
              },
              Patch{
                  .identifier = 2,

                  .inputs =
                      {
                          port(21),
                          port(22),
                      },
                  .outputs =
                      {
                          port(23),
                          port(24),
                      },
              },
              Patch{
                  .identifier = 3,
                  .inputs =
                      {
                          port(31),
                      },
                  .outputs =
                      {
                          port(32),
                      },
              },
              Patch{
                  .identifier = 4,
                  .inputs =
                      {
                          port(41),
                          port(42),
                      },
                  .outputs =
                      {
                          port(43),
                      },
              },
          },
      .connections =
          {
              Connection{
                  .fromPatch = 1,
                  .fromPort = 11,
                  .toPatch = 2,
                  .toPort = 21,
              },
              Connection{
                  .fromPatch = 1,
                  .fromPort = 11,
                  .toPatch = 2,
                  .toPort = 22,
              },
              Connection{
                  .fromPatch = 2,
                  .fromPort = 21,
                  .toPatch = 3,
                  .toPort = 31,
              },
              Connection{
                  .fromPatch = 2,
                  .fromPort = 22,
                  .toPatch = 4,
                  .toPort = 41,
              },
              Connection{
                  .fromPatch = 3,
                  .fromPort = 32,
                  .toPatch = 4,
                  .toPort = 42,
              },
              Connection{
                  .fromPatch = 4,
                  .fromPort = 43,
                  .toPatch = 5,
                  .toPort = 51,
              },
              Connection{
                  .fromPatch = 1,
                  .fromPort = 11,
                  .toPatch = 5,
                  .toPort = 52,
              },
          },
  };

  std::vector<ID> expected = {1, 2, 3, 4, 5};

  std::vector<PatchID> seeds = findSeeds(rootPatch);
  auto backwardsEdges = std::make_shared<BackwardsEdges>();
  std::vector<ID> actual =
      topologicalSortDFSIncomingConsumers(seeds, rootPatch, backwardsEdges);
  XCTAssertEqual(expected, actual);
}

- (void)testGraphWithCyclesEvaluated {
  /*

               10               20              30
          +----------+     +----------+     +----------+
          |          |     |          |     |          |
          | 11     13+------>21    22+------->31    32+---+
      +---->12       |     |          |     |          |  |
      |   |          |     |          |     |          |  |
      |   +----------+     +----------+     +----------+  |
      |                                                   |
      |                                                   |
      +---------------------------------------------------+

   */

  Patch root = {
      .identifier = 1000,
      .name = "ROOT",
      .subpatches =
          {
              // These are in reverse order so it decides that 30 is the end
              {
                  .identifier = 30,
                  .name = "Splitter 30",
                  .builtin = Builtin::SPLITTER,
                  .inputs = {port(31)},
                  .outputs = {port(32)},
              },
              {
                  .identifier = 20,
                  .name = "Splitter 20",
                  .builtin = Builtin::SPLITTER,
                  .inputs = {port(21)},
                  .outputs = {port(22)},
              },
              {
                  .identifier = 10,
                  .name = "Add 10",
                  .builtin = Builtin::ADDITION,
                  .inputs = {port(11), port(12)},
                  .outputs = {port(13)},
              },
          },
      .connections = {
          {
              .fromPatch = 10,
              .toPatch = 20,
              .fromPort = 13,
              .toPort = 21,
          },
          {
              .fromPatch = 20,
              .toPatch = 30,
              .fromPort = 22,
              .toPort = 31,
          },
          {
              .fromPatch = 30,
              .toPatch = 10,
              .fromPort = 32,
              .toPort = 12,
          }}};

  std::vector<ID> expectedSort = {10, 20, 30};
  // Expect that 30 -> 10 is backwards
  std::unordered_set<Connection> expectedBackwardEdges = {Connection{
      .fromPatch = 30,
      .toPatch = 10,
      .fromPort = 32,
      .toPort = 12,
  }};

  std::vector<PatchID> seeds = {30};
  auto actualBackwardEdges = std::make_shared<BackwardsEdges>();
  std::vector<ID> actualSort =
      topologicalSortDFSIncomingConsumers(seeds, root, actualBackwardEdges);

  XCTAssertEqual(actualSort, expectedSort);
  XCTAssertEqual(*actualBackwardEdges, expectedBackwardEdges);

  const auto container = std::make_shared<const Patch>(root);
  auto rootExecPatch = ExecPatch(root);
  const auto portMap =
      std::make_shared<const PortMap>(createPortMap(rootExecPatch));
  const auto backwardsEdges =
      std::make_shared<const BackwardsEdges>(*actualBackwardEdges);

  auto portToDelayedSourceMap = recordReadsAndWritesFromPorts(
      *(container.get()), backwardsEdges, portMap);
  XCTAssertTrue(portMap->find(11) != portMap->end());
  auto port11 = portMap->at(11);
  XCTAssertEqual(nullptr, port11->rawReadsFrom());

  XCTAssertTrue(portMap->find(32) != portMap->end());
  auto port32 = portMap->at(32);
  XCTAssertTrue(portMap->find(12) != portMap->end());
  auto port12 = portMap->at(12);
  XCTAssertEqual(nullptr, port12->rawReadsFrom()); // Reset when pulled out
  XCTAssertTrue(portToDelayedSourceMap.size() == 1);
  auto it = portToDelayedSourceMap.find(port12);
  XCTAssertNotEqual(it, portToDelayedSourceMap.end());
  XCTAssertEqual(port32, it->second);

  XCTAssertTrue(portMap->find(31) != portMap->end());
  auto port31 = portMap->at(31);
  XCTAssertTrue(portMap->find(22) != portMap->end());
  auto port22 = portMap->at(22);
  XCTAssertEqual(port22, port31->rawReadsFrom());

  XCTAssertTrue(portMap->find(21) != portMap->end());
  auto port21 = portMap->at(21);
  XCTAssertTrue(portMap->find(13) != portMap->end());
  auto port13 = portMap->at(13);
  XCTAssertEqual(port13, port21->rawReadsFrom());
}

- (void)testConnectionFromAndToParentIgnored {
  Patch root = {
      .identifier = 1000,
      .subpatches =
          {
              Patch{
                  .identifier = 100,
                  .inputs = {port(101)},
              },
              Patch{
                  .identifier = 200,
                  .outputs = {port(201)},
              },
              Patch{
                  .identifier = 300,
                  .inputs = {port(301)},
              },
          },
      .connections =
          {
              Connection{
                  .toPort = 101,
                  .fromPort = 1001,
                  .fromPatch = 1000,
                  .toPatch = 100,
              },
              Connection{
                  .toPort = 301,
                  .fromPort = 201,
                  .fromPatch = 200,
                  .toPatch = 300,
              },
          },
      .inputs = {port(1001)},
  };

  std::vector<PatchID> seeds = findSeeds(root);
  auto actualBackwardEdges = std::make_shared<BackwardsEdges>();
  std::vector<ID> actualSort =
      topologicalSortDFSIncomingConsumers(seeds, root, actualBackwardEdges);

  // Note that 100 is not even in the sorted order because it doesn't have any
  // connections to the other subpatches so it doesn't matter which order it
  // executes in.
  std::vector<ID> expectedSort = {200, 300};
  XCTAssertEqual(expectedSort, actualSort);
  XCTAssertEqual(std::unordered_set<Connection>{}, *actualBackwardEdges);
}

@end
