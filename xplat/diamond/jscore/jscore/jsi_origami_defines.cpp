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

#include "jsi_origami_defines.h"

#include <mutex>

#include <diamond/DEReport/DEReport.h>
#include <hermes/CompileJS.h>

#if !defined(_STRINGIFY)
#define __STRINGIFY(_x) #_x
#define _STRINGIFY(_x) __STRINGIFY(_x)
#endif

namespace diamond::js {
static const std::string _coreScriptSourceCode() {
  // clang-format off
    static std::string code =
    _STRINGIFY(
      function _inherits(subClass, superClass) {
        if (typeof superClass !== "function" && superClass !== null) {
          throw new TypeError("Super expression must either be null or a function");
        }
        subClass.prototype = Object.create(superClass && superClass.prototype, { constructor: { value: subClass, writable: true, configurable: true } }); Object.defineProperty(subClass, "prototype", { writable: false }); if (superClass) {
          _setPrototypeOf(subClass, superClass);
        }
      }

      function _setPrototypeOf(o, p) {
        _setPrototypeOf = Object.setPrototypeOf || function _setPrototypeOf(o, p) {
          o.__proto__ = p; return o;
        }; return _setPrototypeOf(o, p);
      }

      function _createSuper(Derived) {
        var hasNativeReflectConstruct = _isNativeReflectConstruct();
        return function _createSuperInternal() {
          var Super = _getPrototypeOf(Derived);
          var result;
          if (hasNativeReflectConstruct) {
            var NewTarget = _getPrototypeOf(this).constructor;
            result = Reflect.construct(Super, arguments, NewTarget);
          } else {
            result = Super.apply(this, arguments);
          } return _possibleConstructorReturn(this, result);
        };
      }

      function _possibleConstructorReturn(self, call) {
        if (call && (typeof call === "object" || typeof call === "function")) {
          return call;
        } else if (call !== void 0) {
          throw new TypeError("Derived constructors may only return object or undefined");
        }
        return _assertThisInitialized(self);
      }

      function _assertThisInitialized(self) {
        if (self === void 0) {
          throw new ReferenceError("this hasn't been initialised - super() hasn't been called");
        }
        return self;
      }

      function _isNativeReflectConstruct() {
        if (typeof Reflect === "undefined" || !Reflect.construct) {
          return false;
        }
        if (Reflect.construct.sham) {
          return false;
        }
        if (typeof Proxy === "function") {
          return true;
        }
        try {
          Boolean.prototype.valueOf.call(Reflect.construct(Boolean, [], function() {})); return true;
        } catch (e) {
          return false;
        }
      }

      function _getPrototypeOf(o) {
        _getPrototypeOf = Object.setPrototypeOf ? Object.getPrototypeOf : function _getPrototypeOf(o) {
            return o.__proto__ || Object.getPrototypeOf(o);
          }; return _getPrototypeOf(o);
      }

      function _classCallCheck(instance, Constructor) {
        if (!(instance instanceof Constructor)) {
          throw new TypeError("Cannot call a class as a function");
        }
      }

      function _defineProperties(target, props) {
        for (var i = 0; i < props.length; i++) {
          var descriptor = props[i]; descriptor.enumerable = descriptor.enumerable || false; descriptor.configurable = true; if ("value" in descriptor) {
            descriptor.writable = true;
          }
          Object.defineProperty(target, descriptor.key, descriptor);
        }
      }

      var __de_preferredVariantType = null;

      function _createClass(Constructor, protoProps, staticProps) {
        if (protoProps) {
          _defineProperties(Constructor.prototype, protoProps);
        }
        if (staticProps) {
          _defineProperties(Constructor, staticProps);
        }
        Object.defineProperty(Constructor, "prototype", { writable: false }); return Constructor;
      }

      // Type and Subtype
      var types = ({
        VARIANT: [-1, 0],
        NUMBER: [0, 0],
        ROTATION: [0, 3],
        PROGRESS: [0, 6],
        SCALE: [0, 6],
        DURATION: [0, 7],
        ANGLE: [0, 8],
        POSITION: [1, 1],
        SIZE: [1, 2],
        ANCHOR: [1, 5],
        POINT3D: [2, 1],
        ROTATION3D: [2, 3],
        COLOR: [30, 0],
        POINT4D: [3, 0],
        MATRIX: [4, 0],
        BOOLEAN: [5, 0],
        PULSE: [5, 1],
        INTEGER: [6, 0],
        LOOP_INDEX: [6, 1],
        ENUM: [6, 2],
        IMAGE: [7, 0],
        VIDEO: [8, 0],
        SOUND: [9, 0],
        PATH: [10, 0],
        STRING: [11, 0],
        MODEL: [12, 0],
        JSON: [13, 0],
        LAYER: [13, 1],
        RAW_DATA: [28, 0]
      });

      var __de_numeric_types = ([
        types.NUMBER,
        types.PROGRESS,
        types.POSITION,
        types.SIZE,
        types.ANCHOR,
        types.POINT3D,
        types.POINT4D,
        types.INTEGER,
      ]);
      var __de_boolean_types = ([
        types.BOOLEAN,
        types.PULSE,
      ]);
      var __de_scalar_types = ([
        types.NUMBER,
        types.PROGRESS,
        types.BOOLEAN,
        types.PULSE,
        types.INTEGER,
        types.ENUM,
      ]);
      var __de_vector_types = ([
        types.POSITION,
        types.SIZE,
        types.ANCHOR,
        types.POINT3D,
        types.POINT4D,
      ]);
      var __de_vec2_types = ([
        types.POSITION,
        types.SIZE,
        types.ANCHOR,
      ]);
      var __de_point_types = ([
        types.POSITION,
        types.ANCHOR,
        types.POINT3D,
        types.POINT4D,
      ]);
      var __de_plusable_types = ([
        types.INTEGER,
        types.NUMBER,
        types.PROGRESS,
        types.POSITION,
        types.SIZE,
        types.ANCHOR,
        types.POINT3D,
        types.POINT4D,
        types.STRING,
      ]);
      var __de_network_types = ([
        types.JSON,
        types.STRING,
        types.IMAGE,
        types.RAW_DATA,
      ]);
      var __de_base64_types = ([
        types.JSON,
        types.IMAGE,
        types.STRING,
        types.RAW_DATA,
      ]);
      var __de_interpolable_types = ([
        types.INTEGER,
        types.NUMBER,
        types.PROGRESS,
        types.POSITION,
        types.SIZE,
        types.ANCHOR,
        types.POINT3D,
        types.POINT4D,
        types.COLOR,
      ]);

      types.NUMERIC = __de_numeric_types;
      types.SCALAR = __de_scalar_types;
      types.VECTOR = __de_vector_types;
      types.VEC2 = __de_vec2_types;
      types.POINT = __de_point_types;
      types.PLUSABLE = __de_plusable_types;
      types.NETWORK = __de_network_types;
      types.BASE64 = __de_base64_types;
      types.INTERPOLABLE = __de_interpolable_types;

      var PortCommand = ({
        GET: 0,
        GET_LOOP: 1,
        SET: 2,
        SET_LOOP: 3,
        IS_DIRTY: 4,
        PULSE: 5
      });

      // Patch

      var Patch = /*#__PURE__*/ function() {
        function Patch() {
          _classCallCheck(this, Patch);

          this._inputs = [];
          this._outputs = [];
          this.needsEvaluate = null;
          this.evaluate = null;
          this.nextTag = 1000;
          this.loopAware = false;
          this.alwaysNeedsToEvaluate = false;
          this.variants = [];
          this._supportedVariants = [];
          this._resolvedVariantType = null;
          this._hasTypeVariance = false;
          this._warnings = [];
        }
        _createClass(
          Patch,
          [{
             key: "dirtyInputs",
             value: function dirtyInputs() {
               var result = [];

               for (var i = 0; i < this.inputs.length; i++) {
                 if (this.inputs[i].isDirty()) {
                   result.push(this.inputs[i]);
                 }
               }

               return result;
             }
           }, {
             key: "type",
             get: function() {
               return this._resolvedVariantType;
             }
           }, {
             key: "inputs",
             get: function() {
               return this._inputs;
             },
             set: function(newValue) {
               var patch = this;
               newValue.forEach(
                 function(port) {
                   if (typeof port === 'object' && port.tag === undefined) {
                     port.tag = patch.nextTag;
                     patch.nextTag++;
                   }
                 }
               );
               this._inputs = newValue;
             }
           }, {
             key: "outputs",
             get: function() {
               return this._outputs;
             },
             set: function(newValue) {
               var patch = this;
               newValue.forEach(
                 function(port) {
                   if (typeof port === 'object' && port.tag === undefined) {
                     port.tag = patch.nextTag;
                     patch.nextTag++;
                   }
                 }
               );
               this._outputs = newValue;
             }
           }]
        );
        return Patch;
      } ();

      var PatchPort = /*#__PURE__*/ function() {
        function PatchPort(name, type, defaultValue = 0, enumOptions) {
          _classCallCheck(this, PatchPort);

          this.name = name;
          this.typeInfo = type;
          this.defaultValue = defaultValue;
          this.enumOptions = enumOptions;
        }

        _createClass(
          PatchPort,
          [{
             key: "type",
             get: function() {
               return this.typeInfo;
             },
             set: function(newValue) {
               this.typeInfo = newValue;
             }
           }]
        );

        return PatchPort;
      } ();

      function __de_typeKey(typeInfo) {
        return String(typeInfo[0]) + ":" + String(typeInfo[1]);
      }

      function __de_canonicalTypeInfo(typeInfo) {
        var concreteTypes = ([
          types.NUMBER,
          types.ROTATION,
          types.PROGRESS,
          types.SCALE,
          types.DURATION,
          types.ANGLE,
          types.POSITION,
          types.SIZE,
          types.ANCHOR,
          types.POINT3D,
          types.ROTATION3D,
          types.COLOR,
          types.POINT4D,
          types.MATRIX,
          types.BOOLEAN,
          types.PULSE,
          types.INTEGER,
          types.LOOP_INDEX,
          types.ENUM,
          types.IMAGE,
          types.VIDEO,
          types.SOUND,
          types.PATH,
          types.STRING,
          types.MODEL,
          types.JSON,
          types.LAYER,
          types.RAW_DATA,
        ]);

        for (var i = 0; i < concreteTypes.length; i++) {
          if (__de_typesEqual(typeInfo, concreteTypes[i])) {
            return concreteTypes[i];
          }
        }

        return ([typeInfo[0], typeInfo[1]]);
      }

      function __de_typesEqual(a, b) {
        return Array.isArray(a)
          && Array.isArray(b)
          && a.length >= 2
          && b.length >= 2
          && a[0] === b[0]
          && a[1] === b[1];
      }

      function __de_typeInArray(typeInfo, typeInfos) {
        if (!Array.isArray(typeInfo)) {
          return false;
        }
        for (var i = 0; i < typeInfos.length; i++) {
          if (__de_typesEqual(typeInfo, typeInfos[i])) {
            return true;
          }
        }
        return false;
      }

      var variants = ({
        NUMERIC: __de_numeric_types,
        BOOLEAN: __de_boolean_types,
        SCALAR: __de_scalar_types,
        VECTOR: __de_vector_types,
        VEC2: __de_vec2_types,
        POINT: __de_point_types,
        PLUSABLE: __de_plusable_types,
        NETWORK: __de_network_types,
        BASE64: __de_base64_types,
        INTERPOLABLE: __de_interpolable_types,
        isNumeric: function(typeInfo) {
          return __de_typeInArray(typeInfo, __de_numeric_types);
        },
        isBoolean: function(typeInfo) {
          return __de_typeInArray(typeInfo, __de_boolean_types);
        },
        isScalar: function(typeInfo) {
          return __de_typeInArray(typeInfo, __de_scalar_types);
        },
        isVector: function(typeInfo) {
          return __de_typeInArray(typeInfo, __de_vector_types);
        },
        isVec2: function(typeInfo) {
          return __de_typeInArray(typeInfo, __de_vec2_types);
        },
        isPoint: function(typeInfo) {
          return __de_typeInArray(typeInfo, __de_point_types);
        },
        isPlusable: function(typeInfo) {
          return __de_typeInArray(typeInfo, __de_plusable_types);
        },
        isNetworkType: function(typeInfo) {
          return __de_typeInArray(typeInfo, __de_network_types);
        },
        isBase64Type: function(typeInfo) {
          return __de_typeInArray(typeInfo, __de_base64_types);
        },
        isInterpolable: function(typeInfo) {
          return __de_typeInArray(typeInfo, __de_interpolable_types);
        }
      });

      function __de_isConcreteTypeInfo(typeInfo) {
        return Array.isArray(typeInfo)
          && typeInfo.length >= 2
          && typeof typeInfo[0] === "number"
          && typeof typeInfo[1] === "number"
          && typeInfo[0] !== types.VARIANT[0];
      }

      function __de_isVariantTypeInfo(typeInfo) {
        return Array.isArray(typeInfo)
          && typeInfo.length >= 2
          && typeInfo[0] === types.VARIANT[0];
      }

      function __de_collectVariantPorts(patch) {
        var variantPorts = [];
        patch.inputs.forEach(function(input) {
          input.__isVariant = __de_isVariantTypeInfo(input.typeInfo);
          if (input.__isVariant) {
            variantPorts.push(input);
          }
        });
        patch.outputs.forEach(function(output) {
          output.__isVariant = __de_isVariantTypeInfo(output.typeInfo);
          if (output.__isVariant) {
            variantPorts.push(output);
          }
        });
        return variantPorts;
      }

      function __de_flattenVariants(variants, result, warnings) {
        if (!Array.isArray(variants)) {
          return;
        }

        variants.forEach(function(entry) {
          if (__de_isConcreteTypeInfo(entry)) {
            result.push(__de_canonicalTypeInfo(entry));
          } else if (Array.isArray(entry)) {
            __de_flattenVariants(entry, result, warnings);
          } else {
            warnings.push("JavaScript patch ignored an invalid patch.variants entry.");
          }
        });
      }

      function __de_uniqueVariants(variants, warnings) {
        var seen = {};
        var result = [];
        variants.forEach(function(typeInfo) {
          var key = __de_typeKey(typeInfo);
          if (seen[key]) {
            warnings.push("JavaScript patch had duplicate patch.variants entries; duplicates were ignored.");
            return;
          }
          seen[key] = true;
          result.push(typeInfo);
        });
        return result;
      }

      function __de_resolvePatchVariants(patch) {
        var warnings = [];
        var variantPorts = __de_collectVariantPorts(patch);
        var hasVariantPorts = variantPorts.length > 0;
        var flattenedVariants = [];
        __de_flattenVariants(patch.variants, flattenedVariants, warnings);
        var supportedVariants = __de_uniqueVariants(flattenedVariants, warnings);
        var preferredVariant = __de_isConcreteTypeInfo(__de_preferredVariantType)
          ? __de_preferredVariantType
          : null;
        var defaultVariant = types.NUMBER;
        var resolvedVariant = null;

        if (!hasVariantPorts) {
          if (supportedVariants.length > 0) {
            warnings.push("JavaScript patch defined patch.variants but has no VARIANT inputs or outputs; patch.variants was ignored.");
          }
          supportedVariants = [];
        } else if (supportedVariants.length === 0) {
          warnings.push("JavaScript patch has VARIANT ports but patch.variants is empty; defaulting to NUMBER.");
          supportedVariants = [defaultVariant];
        } else if (supportedVariants.length === 1) {
          warnings.push("JavaScript patch has VARIANT ports but only one supported variant; treating it as a concrete patch.");
        }

        if (preferredVariant) {
          for (var i = 0; i < supportedVariants.length; i++) {
            if (__de_typesEqual(preferredVariant, supportedVariants[i])) {
              resolvedVariant = supportedVariants[i];
              break;
            }
          }
        }

        if (!resolvedVariant && supportedVariants.length > 0) {
          resolvedVariant = supportedVariants[0];
        }

        if (!resolvedVariant) {
          if (patch.inputs.length > 0) {
            resolvedVariant = patch.inputs[0].typeInfo;
          } else if (patch.outputs.length > 0) {
            resolvedVariant = patch.outputs[0].typeInfo;
          } else {
            resolvedVariant = defaultVariant;
          }
        }

        variantPorts.forEach(function(port) {
          port.typeInfo = resolvedVariant;
        });

        patch._supportedVariants = supportedVariants;
        patch._resolvedVariantType = resolvedVariant;
        patch._hasTypeVariance = hasVariantPorts && supportedVariants.length > 1;
        patch._warnings = warnings;
      }

      var PatchInput = /*#__PURE__*/ function(_PatchPort) {
        _inherits(PatchInput, _PatchPort);

        var _super = _createSuper(PatchInput);

        function PatchInput() {
          _classCallCheck(this, PatchInput);

          return _super.apply(this, arguments);
        }

        _createClass(
          PatchInput,
          [{
             key: "isDirty",
             value: function isDirty() {
               return _objc_portCommand(PortCommand.IS_DIRTY, this.tag);
             }
           }, {
             key: "value",
             get: function() {
               return _objc_portCommand(PortCommand.GET, this.tag);
             }
           }, {
             key: "values",
             get: function() {
               return _objc_portCommand(PortCommand.GET_LOOP, this.tag);
             }
           }, {
             key: "readRising",
             value: function readRising() {
               return this.isDirty() && this.value;
             }
           }, {
             key: "readFalling",
             value: function readFalling() {
               return this.isDirty() && !this.value;
             }
           }]
        );

        return PatchInput;
      } (PatchPort);
      var PatchOutput = /*#__PURE__*/ function(_PatchPort2) {
        _inherits(PatchOutput, _PatchPort2);

        var _super2 = _createSuper(PatchOutput);

        function PatchOutput() {
          _classCallCheck(this, PatchOutput);

          return _super2.apply(this, arguments);
        }

        _createClass(
          PatchOutput,
          [{
             key: "value",
             get: function() {
               return this._value;
             },
             set: function(newValue) {
               this._value = newValue;

               _objc_portCommand(PortCommand.SET, this.tag, newValue);
             }
           }, {
             key: "values",
             get: function() {
               return this._values;
             },
             set: function(newValues) {
               this._values = newValues;

               _objc_portCommand(PortCommand.SET_LOOP, this.tag, newValues);
             }
           }, {
             key: "pulse",
             value: function pulse() {
               _objc_portCommand(PortCommand.PULSE, this.tag);
             }
           }]
        );

        return PatchOutput;
      } (PatchPort);

      // Verifying Methods:

      function __de_verifyPort(port) {
        if (typeof port.typeInfo !== "object" || port.typeInfo.constructor !== Array || port.typeInfo.length !== 2
            || typeof port.typeInfo[0] !== "number" || typeof port.typeInfo[1] !== "number") {
          return "One of the patch's ports has an invalid type.";
        }
        if (!(Array.isArray(port.enumOptions) || port.enumOptions === undefined)) {
          return "One of the patch's ports enumOptions are not set properly as an array of strings.";
        }
        if (Array.isArray(port.enumOptions) && (port.typeInfo[0] != 6 || port.typeInfo[1] != 2)) {
          return "One of the patch's ports has enumOptions but the type is not ENUM";
        }
      }

      function __de_verifyInput(input) {
        if (typeof input !== "object" || input.constructor !== PatchInput) {
          return "One of the patch's inputs was not valid.";
        }
        if (typeof input.isDirty !== "function") {
          return "One of the inputs' isDirty functions was modified improperly.";
        }
        if (typeof input.readRising !== "function") {
          return "One of the inputs' readRising functions was modified improperly.";
        }
        if (typeof input.readFalling !== "function") {
          return "One of the inputs' readFalling functions was modified improperly.";
        }

        return __de_verifyPort(input);
      }

      function __de_verifyOutput(output) {
        if (typeof output !== "object" || output.constructor !== PatchOutput) {
          return "One of the patch's outputs was not valid.";
        }
        if (typeof output.pulse !== "function") {
          return "One of the outputs' pulse functions was modified improperly.";
        }

        return __de_verifyPort(output);
      }

      function __de_verifyPatch(patch) {
        if (typeof patch !== "object" || patch.constructor !== Patch) {
          return "The file did not export a valid Patch object. (exported " + patch + ")";
        }
        if (patch._inputs.constructor !== Array) {
          return "The patch inputs are not properly configured.";
        }
        if (patch._outputs.constructor !== Array) {
          return "The patch outputs are not properly configured.";
        }
        if (typeof patch.nextTag !== "number") {
          return "The patch's nextTag field was modified improperly.";
        }
        if (typeof patch.loopAware !== "boolean") {
          return "The patch's loopAware field was modified improperly.";
        }
        if (typeof patch.alwaysNeedsToEvaluate !== "boolean") {
          return "The patch's alwaysNeedsToEvaluate field was modified improperly.";
        }
        if (typeof patch.dirtyInputs !== "function") {
          return "The patch's dirtyInputs function was modified improperly.";
        }
        __de_resolvePatchVariants(patch);
        var portResponse = undefined;
        patch.inputs.every(
          function(input) {
            portResponse = __de_verifyInput(input);
            return (portResponse === undefined);
          }
        );
        if (portResponse) {
          return portResponse;
        }

        patch.outputs.every(
          function(output) {
            portResponse = __de_verifyOutput(output);
            return (portResponse === undefined);
          }
        );
        if (portResponse) {
          return portResponse;
        }
      }

      // Math Expression eval
      function _expressionEval(patch, evalIndexFn) {
        // Initialize empty output value loops for each output.
        var outputValues = [];
        for (var i = 0; i < patch.outputs.length; i++) {
          outputValues[i] = [];
        }

        // Grab the values for each port here and store, so we do not have
        // to go back to Objective-C to get them for down below. Compute the
        // max loop count here so that we can use that to modulo to find the
        // value for each loop index below.
        var inputValues = [];
        var maxLoopCount = 1;
        for (var i = 0; i < patch.inputs.length; i++) {
          inputValues[i] = patch.inputs[i].values;
          var count = inputValues[i].length;
          if (count > maxLoopCount) {
            maxLoopCount = count;
          }
        }

        // For each desired loop index, grab the appropriate value and evaluate.
        for (var loopIndex = 0; loopIndex < maxLoopCount; loopIndex++) {
          var inputValuesForLoopIndex = [];
          for (var i = 0; i < patch.inputs.length; i++) {
            inputValuesForLoopIndex[i] = inputValues[i][loopIndex % inputValues[i].length]
          }
          evalIndexFn(inputValuesForLoopIndex, outputValues, loopIndex);
        }

        // Copy the output values onto the output ports.
        for (var i = 0; i < patch.outputs.length; i++) {
          patch.outputs[i].values = outputValues[i];
        }
      }

      // The JavaScript patch does not support reading or writing to ports of the
      // following types, so we shouldn't query them to trigger the onrising/onfalling
      // handlers or save their previous values.
      var _unreadable_types = ([
        types.MATRIX[0],
        types.IMAGE[0],
        types.VIDEO[0],
        types.SOUND[0],
        types.PATH[0],
        types.MODEL[0],
        types.LOOP_INDEX[0],
        types.LAYER[0],
        ]);

      function __de_eval(patch) {
        var dirty = patch.dirtyInputs();

        // NOTE: If this patch did not have a needsEvaluate function defined, we will
        // only call this when any input is dirty, but that's fine, since this only
        // ever does something when an input is dirty.
        dirty.forEach(
          function(input) {
            if (typeof input.onchange === "function") {
              input.onchange();
            }
            if (!_unreadable_types.includes(input.type[0])) {
              if (typeof input.onrising === 'function' && input.value) {
                input.onrising();
              }
              if (typeof input.onfalling === 'function' && !input.value) {
                input.onfalling();
              }
            }
          }
        );

        // If called without a needsEvaluate function, then we knew externally
        // that we should evaluate this, so only change if needsEvaluate provided.
        var shouldEvaluate = true;
        if (typeof patch.needsEvaluate === "function") {
          shouldEvaluate = patch.needsEvaluate();
        }

        if (typeof patch.evaluate === "function" && shouldEvaluate) {
          patch.evaluate();
        }

        patch.inputs.forEach(
          function(input) {
            if (!_unreadable_types.includes(input.type[0])) {
              input.lastValue = input.value;
            }
          }
        );
        var shouldRenderLayer = shouldEvaluate || dirty.length > 0;
        return shouldRenderLayer;
      }

      // Glue code for Image constructor in JS.
      function Image(...args) {
        val = ImageFn(...args);
        Object.setPrototypeOf(val, ImageFn.prototype);
        return val;
      }
      Image.prototype = ImageFn.prototype;

    );
    // clang-format on
    return code;
    }

    const std::string coreScript() {
      static std::once_flag t;
      static std::string compiled;
      std::call_once(t, [&]() {
        std::string source = _coreScriptSourceCode();
        std::string bytecode;
        const bool success = hermes::compileJS(source, bytecode);
        if (!success) {
          DEReportMustFix(
              "Errors compiling the main JS script. This is pretty bad, please fix ASAP");
        } else {
          compiled = bytecode;
        }
      });
      return compiled;
    }
    } // namespace diamond::js
