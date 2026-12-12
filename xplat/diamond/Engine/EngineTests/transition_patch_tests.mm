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

#include "../Engine/builtins/TransitionPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface TransitionTest : BuiltinTest
@end

@implementation TransitionTest

- (Builtin)builtin {
  return Builtin::TRANSITION;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<TransitionPatch>();
}

- (void)testTransition:(Value)start
                   end:(Value)end
              progress:(Float)progress
              expected:(Value)expected {
  [self setInputValue:start forPortTag:TransitionPatch::Ports::START];
  [self setInputValue:end forPortTag:TransitionPatch::Ports::END];
  [self setInputValue:progress forPortTag:TransitionPatch::Ports::PROGRESS];

  [self evaluate];
  Value output = [self getOutputValueForPortTag:TransitionPatch::Ports::OUTPUT];

  XCTAssertEqual(expected, output);
}

- (void)testTransitions:(Float)start
                    end:(Float)end
               progress:(Float)progress
               expected:(Float)expected {
  // supports Integer, Float, Vector
  auto proto = TransitionPatch();

  // Integer
  [self setPatch:*proto.prototypeByType<Type::INTEGER>()];
  [self testTransition:Integer(start)
                   end:Integer(end)
              progress:progress
              expected:Integer(expected)];

  // Float
  [self setPatch:*proto.prototypeByType<Type::FLOAT>()];
  [self testTransition:start end:end progress:progress expected:expected];

  // FloatVec2
  [self setPatch:*proto.prototypeByType<Type::VEC2>()];
  [self testTransition:FloatVec2{start, start}
                   end:FloatVec2{end, end}
              progress:progress
              expected:FloatVec2{expected, expected}];

  // FloatVec3
  [self setPatch:*proto.prototypeByType<Type::VEC3>()];
  [self testTransition:FloatVec3{start, start, start}
                   end:FloatVec3{end, end, end}
              progress:progress
              expected:FloatVec3{expected, expected, expected}];

  // FloatVec4
  [self setPatch:*proto.prototypeByType<Type::VEC4>()];
  [self testTransition:FloatVec4{start, start, start, start}
                   end:FloatVec4{end, end, end, end}
              progress:progress
              expected:FloatVec4{expected, expected, expected, expected}];
}

static const Float startValue = 0.0;
static const Float endValue = 10.0;

- (void)testTransitionStartValueAtZero {
  const Float progress = 0.0;
  const Float expected = startValue;
  [self testTransitions:startValue
                    end:endValue
               progress:progress
               expected:expected];
}

- (void)testTransitionEndAtOne {
  const Float progress = 1.0;
  const Float expected = endValue;
  [self testTransitions:startValue
                    end:endValue
               progress:progress
               expected:expected];
}

- (void)testTransitionMiddleAtHalf {
  const Float progress = 0.5;
  const Float expected = startValue + (endValue - startValue) / 2; // middle
  [self testTransitions:startValue
                    end:endValue
               progress:progress
               expected:expected];
}

- (void)testTransitionProgressLessThanZero {
  const Float progress = -0.5;
  const Float expected = startValue + (endValue - startValue) * progress;
  [self testTransitions:startValue
                    end:endValue
               progress:progress
               expected:expected];
}

- (void)testTransitionProgressGreaterThanOne {
  const Float progress = 1.5;
  const Float expected = startValue + (endValue - startValue) * progress;
  [self testTransitions:startValue
                    end:endValue
               progress:progress
               expected:expected];
}

@end
