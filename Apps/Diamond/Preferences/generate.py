#!/usr/bin/env fbpython
# Copyright (c) Meta Platforms, Inc. and affiliates.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

import getopt
import json
import os
import re
import sys
import types
from itertools import chain
from string import Template
from typing import Any, Dict, List


# This script takes the preferences.json file in this directory and generates code in
# Origami that uses those preferences.

CONTEXT_STUDIO = "studio"
CONTEXT_VIEWER = "viewer"


# Represents the processed version of a config
class Preference:
    def __init__(self, preferenceConfig):
        self.preferenceConfig = preferenceConfig

    def enabled(self, context: str) -> bool:
        return enabled(self.preferenceConfig, context)

    def name(self, context: str) -> str:
        return pref(
            self.preferenceConfig,
            "name",
            generateNameForKey(self.key(context)),
            context,
        )

    def kind(self, context: str) -> str:
        return "DEPreferenceKind" + upperCaseFirstChar(
            pref(self.preferenceConfig, "kind", None, context)
        )

    def type(self, context: str) -> str:
        return pref(self.preferenceConfig, "type", None, context)

    def storageType(self, context: str) -> str:
        return pref(self.preferenceConfig, "storage_type", self.type(context), context)

    def explicitCastToType(self, context: str) -> str:
        pType = self.type(context)
        return "" if pType == self.storageType(context) else "({0})".format(pType)

    def explicitCastToStorageType(self, context: str) -> str:
        pStorageType = self.storageType(context)
        return (
            "" if self.type(context) == pStorageType else "({0})".format(pStorageType)
        )

    def typeIsCppEnum(self, context: str) -> bool:
        return pref(self.preferenceConfig, "type_is_cpp_enum", False, context)

    def key(self, context: str) -> str:
        return pref(self.preferenceConfig, "key", None, context)

    def storageKey(self, context: str) -> str:
        return pref(self.preferenceConfig, "storage_key", self.key(context), context)

    def constant(self, context: str) -> str:
        return constantForPreferenceConfig(self.preferenceConfig, context)

    def externalOverride(self, context: str) -> str:
        return pref(self.preferenceConfig, "external_override", None, context)

    def externalDefault(self, context: str) -> str:
        return pref(self.preferenceConfig, "external_default", None, context)

    def customAccessors(self, context: str) -> bool:
        return pref(self.preferenceConfig, "customAccessors", False, context)

    def defaultValue(self, context: str) -> str:
        return generateDefaultValue(self, context)

    def userDefaultsGetter(self, context: str) -> str:
        pStorageType = self.storageType(context)
        if pStorageType == "BOOL":
            return "boolForKey"
        elif pStorageType == "CGFloat":
            return "doubleForKey"
        elif pStorageType == "NSUInteger" or pStorageType == "NSInteger":
            return "integerForKey"
        elif pStorageType == "NSColor *":
            return "colorForKey"
        elif pStorageType.startswith("NSSet"):
            return "setForKey"
        elif pStorageType[-1] == "*":  # Pointer
            return "objectForKey"
        else:
            raise Exception(
                "We do not know how to generate getter for type: {0}.".format(
                    pStorageType
                )
            )

    def userDefaultsSetter(self, context: str) -> str:
        pStorageType = self.storageType(context)
        if pStorageType == "BOOL":
            return "setBool"
        elif pStorageType == "CGFloat":
            return "setDouble"
        elif pStorageType == "NSUInteger" or pStorageType == "NSInteger":
            return "setInteger"
        elif pStorageType == "NSColor *":
            return "setColor"
        elif pStorageType.startswith("NSSet"):
            return "setSet"
        elif pStorageType[-1] == "*":  # Pointer
            return "setObject"
        else:
            raise Exception(
                "We do not know how to generate getter for type: {0}.".format(
                    pStorageType
                )
            )

    def restartRequired(self, context: str) -> bool:
        return pref(self.preferenceConfig, "restart_required", False, context)

    def engine(self) -> bool:
        return self.preferenceConfig.get("engine", False)

    def viewer(self) -> bool:
        return self.preferenceConfig.get("viewer_enabled", False)

    def options(self, context: str) -> List[str]:
        return pref(self.preferenceConfig, "options", None, context)

    def description(self, context: str) -> str:
        return pref(self.preferenceConfig, "description", "", context)

    def windowCategory(self, context: str) -> str:
        return generateStringForOptionalKey(
            self.preferenceConfig, "window_category", context
        )

    def windowSection(self, context: str) -> str:
        return generateStringForOptionalKey(
            self.preferenceConfig, "window_section", context
        )

    def windowDebugOnly(self, context: str) -> bool:
        return pref(self.preferenceConfig, "window_debug_only", False, context)

    def windowInternalOnly(self, context: str) -> bool:
        # This defaults to false for all sections except experiments which default to true.
        return pref(
            self.preferenceConfig,
            "window_internal_only",
            self.windowSection(context) == "experiments",
            context,
        )

    def shouldLogToAnalytics(self, context: str) -> bool:
        return pref(self.preferenceConfig, "should_log", True, context)

    def config(self) -> Dict[str, Any]:
        return self.preferenceConfig


# Schema that is used to validate JSON and document it at the same time. Read to know
# what options are required or optional.
def preferenceSchema():
    schema = {
        ## REQUIRED FIELDS ##
        # Required field specifying the key used to store/access this preference.
        # Should be written like a property such as `somethingLikeThis`.
        "key": {
            "required": True,
            "type": str,
        },
        # Required field specifying the kind of preference. Should be one of:
        # setting or experiment.
        "kind": {
            "required": True,
            "type": str,
            "validator": validatePreferenceKind,
        },
        # Optional task tracking an experiment.
        "task": {
            "required": False,
            "type": str,
        },
        # Required field specifying the type for the preference, such as `BOOL`,
        # `DERecordSource`, or `NSColor *`.
        "type": {
            "required": True,
            "type": str,
        },
        # Required field specifying the default value for this preference when
        # not set. Value should should match the `type`, like `YES`, `3`, or
        # `[NSColor redColor]`.
        "default": {
            "required": True,
            "type": str,
        },
        ## OPTIONAL FIELDS ##
        # Optional field to indicate whether the preference should be enabled.
        # Use studio_enabled and viewer_enabled to enable in different contexts.
        # Defaults to True in Studio and False in Viewer.
        "enabled": {
            "required": False,
            "type": bool,
        },
        # Optional user-facing name for the preference. A reasonable default
        # is extrapolated from the key by turning camelCase into "Camel case".
        "name": {
            "required": False,
            "type": str,
        },
        # Optional allows to indicate that you don't want this property to be
        # backed by user defatuls and you will implement accessors in DEPreferences
        "customAccessors": {
            "required": False,
            "type": bool,
        },
        # Optional user-facing description for the preference that will be
        # shown to give extra context in some areas of Origami.
        "description": {
            "required": False,
            "type": str,
        },
        # Optional value to indicate how to store the preference in user defaults
        # when using custom types.
        "storage_type": {
            "required": False,
            "type": str,
        },
        # Optional value to change the default in external builds of Origami.
        # Requirements the same as the `default` field.
        "external_default": {
            "required": False,
            "type": str,
            "validator": validateCustomDefault,
        },
        # Optional value to change the value in external builds of Origami.
        # This value will always be returned in external builds regardless of
        # the preference value. Requirements the same as the `default` field.
        "external_override": {
            "required": False,
            "type": str,
        },
        # Optional flag to indicate that a restart is needed to apply changes
        # to this preference.
        "restart_required": {
            "required": False,
            "type": bool,
        },
        # Optional flag to indicate that this type is a cpp enum to help determine
        # how to build the generated values from the provided values. With this,
        # we concatenate the storage_type with the values.
        "type_is_cpp_enum": {
            "required": False,
            "type": bool,
            "validator": validatePreferenceConfigTypeIsCppEnum,
        },
        # Optional field to list the set of available options for a value for
        # display to the user. Should be an array of dictionaries for each option,
        # with each having a name and a value, which follows the requirements
        # for the `default` field.
        "options": {
            "required": False,
            "type": list,
            "validator": validatePreferenceConfigOptions,
        },
        # Optional field to indicate which category to show this preference on
        # in the preference window. This is a key that maps to a preference pane.
        # Requires window_section to also be set.
        "window_category": {
            "required": False,
            "type": str,
            "validator": validatePreferenceWindowCategory,
        },
        # Optional field to indicate which section to show this preference on
        # in the preference window. This is shown to the user to group preferences
        # on a preference pane. Requires window_category to also be set.
        "window_section": {
            "required": False,
            "type": str,
            "validator": validatePreferenceWindowSection,
        },
        # Optional field to indicate whether the preference only shows up in
        # the preference window on debug builds only.
        "window_debug_only": {
            "required": False,
            "type": bool,
            "validator": validatePreferenceWindowBool,
        },
        # Optional field to indicate whether the preference only shows up in
        # the preference window on internal builds only.
        "window_internal_only": {
            "required": False,
            "type": bool,
            "validator": validatePreferenceWindowBool,
        },
        # Optional field to add a comment in the configuration. Ignored.
        "comment": {
            "required": False,
            "type": str,
        },
        # Optional field to indicate what key to store the value in user defaults.
        # This makes it easy to keep the same accessors but revert the value.
        "storage_key": {
            "required": False,
            "type": str,
        },
        # Optional field to indicate that the preference should be available in the engine.
        # Only supports boolean values for now.
        "engine": {
            "required": False,
            "type": bool,
            "validator": validatePreferenceEngine,
        },
        # Optional field to indicate whether to log to
        # Only supports boolean values for now.
        "should_log": {
            "required": False,
            "type": bool,
        },
    }

    # Validate the validation!
    for key, item in schema.items():
        if "required" not in item or (
            type(item["required"]) is not bool
            and type(item["required"]) is not types.LambdaType
        ):
            raise Exception('Schema for "%s" must contain "required" as bool.' % (key))
        if "type" not in item or not isinstance(item["type"], type):
            raise Exception('Schema for "%s" must contain "type" as type.' % (key))

    return schema


# Validates that the preference configs have required information
def validatePreferenceConfigs(preferenceConfigs):
    for preferenceConfig in preferenceConfigs:
        if type(preferenceConfig) is not dict:
            raise Exception(
                'Config for "%s" must be a dictionary.' % (preferenceConfig["key"])
            )
        validatePreferenceConfig(preferenceConfig)


# Validates that the preference config has required information
def validatePreferenceConfig(preferenceConfig):
    for context in [CONTEXT_STUDIO, CONTEXT_VIEWER]:
        if not enabled(preferenceConfig, context):
            continue
        validatePreferenceConfigContext(preferenceConfig, context)


def validatePreferenceConfigContext(preferenceConfig, context):
    pKey = preferenceConfig["key"]

    schema = preferenceSchema()
    for key, item in schema.items():
        value = pref(preferenceConfig, key, None, context)

        # Make sure it exists if required, skip if optional and does not exist.
        if value is None:
            required = item.get("required", False)
            if required is True:
                raise Exception(
                    "Config for %s does not have required key: %s." % (pKey, key)
                )
            elif (
                type(required) is types.LambdaType
                and required(preferenceConfig) is True
            ):
                raise Exception(
                    "Config for %s does not have required key: %s." % (pKey, key)
                )
            else:
                continue

        # Make sure the type is correct
        if type(value) is not item["type"]:
            raise Exception(
                "Config for %s has incorrect type (%s) for key: %s. Expected: %s"
                % (pKey, type(value), key, item["type"])
            )

        # Allow custom validation
        if "validator" in item:
            item["validator"](value, key, pKey, preferenceConfig, context)

    # Check for any keys present in config that are not in schema
    schemaKeys = list(chain(*map(lambda x: validKeys(x), schema.keys())))
    configKeys = list(preferenceConfig.keys())
    unknownKeys = [x for x in configKeys if x not in schemaKeys]
    if len(unknownKeys):
        raise Exception(
            "Unknown keys found in preference config %s: {%s}." % (pKey, unknownKeys)
        )


# Validates options in preference config
def validatePreferenceConfigOptions(options, cKey, pKey, preferenceConfig, context):
    for option in options:
        # Make sure each option is a dictionary
        if type(option) is not dict:
            raise Exception(
                "Config for %s has invalid option; must be a dictionary: %s"
                % (pKey, option)
            )

        for key in ["name", "value"]:
            if key not in option:
                raise Exception(
                    "Options must contain '%s' strings in %s." % (key, pKey)
                )
            if type(option[key]) is not str:
                raise Exception("Option key '%s' must be a string in %s." % (key, pKey))


# Validates options in preference config
def validatePreferenceConfigTypeIsCppEnum(
    typeIsCppEnum, cKey, pKey, preferenceConfig, context
):
    if typeIsCppEnum and pref(preferenceConfig, "storage_type", None, context) is None:
        raise Exception(
            "Cannot set 'type_is_cpp_enum' when no enum specified"
            " in 'storage_type': %s" % (pKey)
        )


# Validates the window category config
def validatePreferenceWindowCategory(
    windowCategory, cKey, pKey, preferenceConfig, context
):
    # Make sure that window_section is also set
    if (
        len(windowCategory)
        and pref(preferenceConfig, "window_section", None, context) is None
    ):
        raise Exception(
            "Cannot set 'window_category' and not also set 'window_section': %s"
            % (pKey)
        )

    # Make sure that the category exists, since these map to panes.
    validCategories = [
        "general",
        "canvas",
        "graph",
        "viewer",
        "experiments",
    ]
    if windowCategory not in validCategories:
        raise Exception(
            "'window_category' must be one of %s but '%s' provided: %s"
            % (validCategories, windowCategory, pKey)
        )


# Validates the window section config
def validatePreferenceWindowSection(
    windowSection, cKey, pKey, preferenceConfig, context
):
    # Make sure that the window_category is also set
    if (
        len(windowSection)
        and pref(preferenceConfig, "window_category", None, context) is None
    ):
        raise Exception(
            "Cannot set 'window_section' and not also set 'window_category': %s"
            % (pKey)
        )


# Validates the window booleans
def validatePreferenceWindowBool(windowBool, cKey, pKey, preferenceConfig, context):
    # Make sure that window_category and window_section are also set
    if (
        pref(preferenceConfig, "window_category", None, context) is None
        and pref(preferenceConfig, "window_section", None, context) is None
    ):
        raise Exception(
            "Cannot set '%s' without also setting 'window_category'"
            " and 'window_section': %s" % (cKey, pKey)
        )


# Validates that the kind of preference is one of the expected kinds.
def validatePreferenceKind(kind, cKey, pKey, preferenceConfig, context):
    options = ["setting", "experiment", "state"]
    if kind not in options:
        raise Exception(
            "Kind '%s' is not a supported kind; must be one of %s." % (kind, options)
        )
    if kind == "state" and (
        pref(preferenceConfig, "window_category", None, context) is not None
        or pref(preferenceConfig, "window_section", None, context) is not None
        or pref(preferenceConfig, "window_debug_only", None, context) is not None
        or pref(preferenceConfig, "window_internal_only", None, context) is not None
    ):
        raise Exception(
            'Cannot set "kind" to "state" and also define "window_*" properties '
            'as those are only for "preference" or "experiment".'
        )


# Validates that a custom default is actually different from the standard default
def validateCustomDefault(customDefault, cKey, pKey, preferenceConfig, context):
    if pref(preferenceConfig, "default", None, context) == customDefault:
        raise Exception(
            "Custom default '%s' has same value '%s' as standard default. "
            "You should update or remove the custom default." % (cKey, customDefault)
        )


# Validates that engine preferences are only bools
def validatePreferenceEngine(engineBool, cKey, pKey, preferenceConfig, context):
    # Make sure that the type is supported in engine.
    pType = pref(preferenceConfig, "type", None, context)
    if engineTypeForPreferenceType(pType) is None:
        raise Exception("Type is not supported as an engine preference: %s" % (pKey))


# Returns the key formatted for the context
def keyForContext(key, context):
    return context + "_" + key


# Returns the valid keys including contexts for the key
def validKeys(key):
    return [
        key,
        keyForContext(key, CONTEXT_STUDIO),
        keyForContext(key, CONTEXT_VIEWER),
    ]


# Makes the first character upper case, preserving the rest
def upperCaseFirstChar(str):
    return str[0].upper() + str[1:]


# Makes the first character lower case, preserving the rest
def lowerCaseFirstChar(str):
    return str[0].lower() + str[1:]


# Returns the constant for the preference config.
def constantForPreferenceConfig(preferenceConfig, context):
    return "kDEPreference" + upperCaseFirstChar(
        pref(preferenceConfig, "key", None, context)
    )


# First checks if "context_key" exists, then "key", and then returns result.
def pref(preferenceConfig, key, defaultValue, context):
    result = preferenceConfig.get(keyForContext(key, context), None)
    if result is None:
        result = preferenceConfig.get(key, defaultValue)
    return result


# Whether the preference is enabled in the given context
def enabled(preferenceConfig, context):
    if preferenceConfig.get("engine", False):
        # Engine preferences appear in all contexts
        return True
    elif context == CONTEXT_STUDIO:
        # Studio defaults to true if studio_enabled and enabled not set.
        return preferenceConfig.get(
            "studio_enabled", preferenceConfig.get("enabled", True)
        )
    elif context == CONTEXT_VIEWER:
        # Viewer defaults to false if viewer_enabled and enabled not set.
        return preferenceConfig.get(
            "viewer_enabled", preferenceConfig.get("enabled", False)
        )
    else:
        # Unknown context
        return False


# Format a variable declaration
def variableDeclaration(typeStr: str, nameStr: str):
    # Space between if not a pointer
    formatString = "{0}{1}" if typeStr[-1] == "*" else "{0} {1}"
    return formatString.format(typeStr, nameStr)


def generateAllContexts(function, preferences):
    # Returns code for given context or None if not enabled
    def code(preference: Preference, context: str) -> str:
        return function(preference, context) if preference.enabled(context) else None

    result = ""
    for preference in preferences:
        studioCode = code(preference, CONTEXT_STUDIO)
        viewerCode = code(preference, CONTEXT_VIEWER)

        # Skip completely if nothing for this preference
        if studioCode is None and viewerCode is None:
            continue

        hasPrevious = False

        if studioCode is not None:
            # Anything in Studio will be included when TARGET_OS_OSX so that this
            # preference will be available to automation.
            result += ("#elif" if hasPrevious else "#if") + " TARGET_OS_OSX\n"
            result += studioCode
            hasPrevious = True
        if viewerCode is not None:
            # Anything in Studio will be included when TARGET_OS_IPHONE so that this
            # preference will be available to automation.
            result += ("#elif" if hasPrevious else "#if") + " TARGET_OS_IPHONE\n"
            result += viewerCode
            hasPrevious = True
        if hasPrevious:
            result += "#endif\n"
        result += "\n"

    return result


# Returns the value represented by the preference in an object value.
def objectValueForInPreference(value, preference, context):
    pType = preference.type(context)
    pStorageType = preference.storageType(context)

    # Add type prefix if a cpp enum
    if preference.typeIsCppEnum(context):
        value = pType + "::" + value

    # Cast if the type differs from storage type.
    staticCast = pType != pStorageType
    if staticCast:
        value = "static_cast<%s>(%s)" % (pStorageType, value)

    typeCanBeBoxedWithoutParen = (
        pStorageType == "BOOL"
        or pStorageType == "NSUInteger"
        or pStorageType == "NSInteger"
    )

    if typeCanBeBoxedWithoutParen and not staticCast:
        # If the type can be boxed without parens and does not have a static cast,
        # just use @.
        return "@" + value
    elif (typeCanBeBoxedWithoutParen and staticCast) or pStorageType == "CGFloat":
        # If the type can be boxed without parens but has a static cast or is a type
        # that needs parens, then use @().
        return "@(" + value + ")"
    elif pStorageType[-1] == "*":
        # Return pointer values as is.
        return value
    else:
        raise Exception(
            "We do not know how to get object value for type: {0}." % (pStorageType)
        )
        return "nil"


def generateHeaderForwardDeclarations(preferences):
    def helper(preference, context):
        pType = preference.type(context)
        pStorageType = preference.storageType(context)
        if pType != pStorageType:
            return "typedef NS_ENUM({0}, {1});\n".format(pStorageType, pType)
        return None

    return generateAllContexts(helper, preferences)


# Returns the kDEPreference* constant strings for the header.
def generateHeaderConstants(preferences):
    def helper(preference, context):
        return "D_EXTERN NSString *const {0};\n".format(preference.constant(context))

    return generateAllContexts(helper, preferences)


# Returns the kDEPreference* constant strings for the implementation.
def generateImplConstants(preferences):
    def helper(preference, context):
        return 'NSString *const {0} = @"{1}";\n'.format(
            preference.constant(context),
            preference.storageKey(context),
        )

    return generateAllContexts(helper, preferences)


# Returns the items to put in the storage struct for preferences.
def generateImplStorage(preferences):
    def helper(preference, context):
        return (
            "  "
            + variableDeclaration(preference.type(context), preference.key(context))
            + ";\n"
        )

    return generateAllContexts(helper, preferences)


# Returns the items to put in the storage struct for preferences.
def generateImplLoadPrefs(preferences):
    def helper(preference, context):
        loadTemplate = Template(
            "  storage.${key} = "
            "${explicitCast}[userDefaults ${userDefaultsGetter}:${constant}];\n"
        )

        return loadTemplate.substitute(
            key=preference.key(context),
            userDefaultsGetter=preference.userDefaultsGetter(context),
            constant=preference.constant(context),
            explicitCast=preference.explicitCastToType(context),
        )

    return generateAllContexts(helper, preferences)


# Returns the @properties for the header.
def generateHeaderProperties(preferences):
    def helper(preference, context):
        propertyTemplate = Template(
            "@property (class, nonatomic, ${storage}, ${mutability}) ${variable};\n"
        )
        mutability = "readwrite"
        pType = preference.type(context)
        isPointer = pType[-1] == "*"
        return propertyTemplate.substitute(
            storage=("copy" if isPointer else "assign"),
            variable=variableDeclaration(pType, preference.key(context)),
            mutability=mutability,
        )

    return generateAllContexts(helper, preferences)


# Returns the property getter and setter for the implementation of a
# preference.
def generateImplProperty(preference, context):
    if preference.customAccessors(context):
        return None

    pKey = preference.key(context)
    pConstant = preference.constant(context)
    pType = preference.type(context)
    pStorageType = preference.storageType(context)
    pUserDefaultsGetter = preference.userDefaultsGetter(context)
    pUserDefaultsSetter = preference.userDefaultsSetter(context)
    pExternalOverride = preference.externalOverride(context)

    # Getter
    pExternalOverride = preference.externalOverride(context)
    if pExternalOverride is not None:
        getterTemplate = Template(
            "+ (${type})${accessor}\n"
            "{\n"
            "#if INTERNAL_BUILD\n"
            "  return _preferenceStorage().${key};\n"
            "#else\n"
            "  return ${explicitCast}${externalOverride};\n"
            "#endif\n"
            "}\n"
        )
    else:
        getterTemplate = Template(
            "+ (${type})${accessor}\n{\n  return _preferenceStorage().${key};\n}\n"
        )

    # Put it all together
    result = getterTemplate.substitute(
        accessor=pKey,
        key=pKey,
        type=pType,
        constant=pConstant,
        explicitCast=preference.explicitCastToType(context),
        externalOverride=pExternalOverride,
    )
    result += "\n"

    # If a different storage_key is specified, then add a getter for that as
    # well, since sometimes we access this directly on DEPreferences by key.
    pStorageKey = preference.storageKey(context)
    if pStorageKey is not preference.key(context):
        result += getterTemplate.substitute(
            accessor=pStorageKey,
            key=pKey,
            type=pType,
            constant=pConstant,
            userDefaultsGetter=pUserDefaultsGetter,
            explicitCast=preference.explicitCastToType(context),
            externalOverride=pExternalOverride,
        )
        result += "\n"

    # Generate setter
    engineSetter = ""
    # Also set in engine if an engine preference and it is not the editor or does not require restart
    if preference.engine() and (
        context == CONTEXT_VIEWER or not preference.restartRequired(context)
    ):
        engineSetterTemplate = Template(
            "  diamond::engine::preferences::set${upperCaseKey}(${explicitCast}${value});\n"
        )
        engineSetter = engineSetterTemplate.substitute(
            value=pKey,
            upperCaseKey=upperCaseFirstChar(pKey),
            explicitCast=preference.explicitCastToType(context),
        )

    # Setter
    setterTemplate = Template(
        "+ (void)set${upperCaseKey}:(${type})${value}\n"
        "{\n"
        "  _preferenceStorage().${key} = ${value};\n"
        "  [[NSUserDefaults standardUserDefaults] ${userDefaultsSetter}:${explicitCast}${value}"
        " forKey:${constant}];\n"
        "${engineSetter}"
        "}\n"
    )
    result += setterTemplate.substitute(
        key=pKey,
        value=pKey,
        upperCaseKey=upperCaseFirstChar(pKey),
        type=pType,
        constant=pConstant,
        userDefaultsSetter=pUserDefaultsSetter,
        explicitCast=preference.explicitCastToStorageType(context),
        engineSetter=engineSetter,
    )
    result += "\n"

    # Reset
    resetTemplate = Template(
        "+ (void)reset${upperCaseKey}\n"
        "{\n"
        "  NSUserDefaults *userDefaults = [NSUserDefaults standardUserDefaults];\n"
        "  [userDefaults removeObjectForKey:${constant}];\n"
        "\n"
        "  ${variable} = ${explicitCast}[userDefaults ${userDefaultsGetter}:${constant}];\n"
        "  _preferenceStorage().${key} = ${value};\n"
        "${engineSetter}"
        "}\n"
    )
    result += resetTemplate.substitute(
        key=pKey,
        value=pKey,
        variable=variableDeclaration(pType, pKey),
        upperCaseKey=upperCaseFirstChar(pKey),
        constant=pConstant,
        userDefaultsGetter=pUserDefaultsGetter,
        engineSetter=engineSetter,
        explicitCast=preference.explicitCastToType(context),
    )

    return result


# Returns the property getters and setters for the implementation.
def generateImplProperties(preferences):
    return generateAllContexts(generateImplProperty, preferences)


def generateDefaultValue(preference, context):
    result = ""

    preferenceConfig = preference.config()
    rawDefault = pref(preferenceConfig, "default", None, context)
    rawExternalDefault = pref(preferenceConfig, "external_default", None, context)

    # We need to handle external if different external defaults
    externalHasDifferentDefaults = rawExternalDefault is not None

    # Start macro if we have to vary for external
    if externalHasDifferentDefaults:
        result += "\n#if INTERNAL_BUILD\n"

    # Add default
    result += objectValueForInPreference(rawDefault, preference, context)

    # End macro and handle external if we have to vary for external
    if externalHasDifferentDefaults:
        # One or both of these may be set to get here, so fallback to general default if not set
        desiredExternalDefault = (
            rawDefault if rawExternalDefault is None else rawExternalDefault
        )
        result += "\n#else\n"
        result += objectValueForInPreference(
            desiredExternalDefault, preference, context
        )
        result += "\n#endif\n"

    return result


# Returns the preference objects.
def generateImplPrefObjects(preferences):
    return generateAllContexts(generateImplPrefObject, preferences)


def generateDynamicPreferences(preferences):
    def helper(preference, context):
        accessor = generateDynamicPreference(preference, context)
        if accessor is not None:
            return accessor + "\n"
        return None

    return generateAllContexts(helper, preferences)


def generateDynamicPreference(preference, context):
    if not preference.customAccessors(context):
        return None
    dynamicTemplate = Template("@dynamic ${key};")
    return dynamicTemplate.substitute(
        key=preference.key(context),
    )


# Returns a default name based on a camel cased key
def generateNameForKey(key):
    # Borrowed from https://stackoverflow.com/a/29920015
    matches = re.finditer(".+?(?:(?<=[a-z])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])|$)", key)
    words = [m.group(0) for m in matches]
    if len(words) == 1:
        return upperCaseFirstChar(words[0])
    return (
        upperCaseFirstChar(words[0])
        + " "
        + " ".join(map(lowerCaseFirstChar, words[1:]))
    )


# Returns a string with a valid object for the string, if set, otherwise a
# string with nil.
def generateStringForOptionalKey(preferenceConfig, key, context):
    value = pref(preferenceConfig, key, None, context)
    if value is not None:
        return '@"' + value + '"'
    else:
        return "nil"


# Returns a BOOL representation for the optional key.
def generateBool(value):
    return "YES" if value else "NO"


# Returns the preference object.
def generateImplPrefObject(preference, context):
    # Use the storage type and declared type to determine the preference type.
    pType = preference.storageType(context)
    pPreferenceType = "DEPreferenceTypeOther"
    if pType == "BOOL":
        pPreferenceType = "DEPreferenceTypeBool"
    elif pType == "CGFloat":
        pPreferenceType = "DEPreferenceTypeFloat"
    elif pType == "NSUInteger":
        pPreferenceType = "DEPreferenceTypeUnsignedInteger"
    elif pType == "NSInteger":
        pPreferenceType = "DEPreferenceTypeInteger"
    elif pType == "NSColor *":
        pPreferenceType = "DEPreferenceTypeColor"
    elif pType == "NSString *":
        pPreferenceType = "DEPreferenceTypeString"
    elif pType == "NSNumber *":
        pPreferenceType = "DEPreferenceTypeNumber"

    # Generate setter template
    prefObjTemplate = Template(
        "      ${constant}:\n"
        "        [[DEPreference alloc]\n"
        '         initWithName:@"${name}"\n'
        '         desc:@"${description}"\n'
        "         key:${constant}\n"
        "         kind:${kind}\n"
        "         getter:${getter}\n"
        "         setter:${setter}\n"
        "         resetter:${resetter}\n"
        "         type:${type}\n"
        "         restartRequired:${restartRequired}\n"
        "         engine:${engine}\n"
        "         options:${options}\n"
        "         windowCategory:${windowCategory}\n"
        "         windowSection:${windowSection}\n"
        "         windowDebugOnly:${windowDebugOnly}\n"
        "         windowInternalOnly:${windowInternalOnly}\n"
        "         snapshotKey:${snapshotKey}\n"
        "         defaultValue:${defaultValue}],\n"
    )

    # Make sure that quotes and new lines are properly escaped.
    outDesc = preference.description(context).replace('"', '\\"').replace("\n", "\\n")

    # Put it all together
    pKey = preference.key(context)
    getter = "@selector({0})".format(pKey)
    setter = "@selector({0})".format("set" + upperCaseFirstChar(pKey) + ":")
    resetter = "@selector({0})".format("reset" + upperCaseFirstChar(pKey))
    snapshotKey = (
        '@"{0}"'.format(pKey) if preference.shouldLogToAnalytics(context) else "nil"
    )
    return prefObjTemplate.substitute(
        name=preference.name(context),
        description=outDesc,
        constant=preference.constant(context),
        key=pKey,
        kind=preference.kind(context),
        getter=getter,
        setter=setter,
        resetter=resetter,
        type=pPreferenceType,
        restartRequired=generateBool(preference.restartRequired(context)),
        engine=generateBool(preference.engine()),
        options=generateImplPrefOptionObjects(preference, context),
        windowCategory=preference.windowCategory(context),
        windowSection=preference.windowSection(context),
        windowDebugOnly=generateBool(preference.windowDebugOnly(context)),
        windowInternalOnly=generateBool(preference.windowInternalOnly(context)),
        snapshotKey=snapshotKey,
        defaultValue=preference.defaultValue(context),
    )


# Returns the array of DEPreferenceOption objects or nil if none
def generateImplPrefOptionObjects(preference, context):
    options = preference.options(context)
    if options is None:
        return "nil"

    # Warn when more than five options; eventually we should have a drop down.
    if len(options) > 5:
        print(
            "WARNING: More than five options is not currently recommended! (%s)"
            % (preference.key(context))
        )

    result = "@[\n"
    for preferenceOption in options:
        result += generateImplPrefOptionObject(preferenceOption, preference, context)
        result += ",\n"
    result += "                   ]"
    return result


# Returns a DEPreferenceOption
def generateImplPrefOptionObject(option, preference, context):
    prefOptionObjTemplate = Template(
        "                   [[DEPreferenceOption alloc]\n"
        '                    initWithName:@"${name}"\n'
        "                    value:${value}]"
    )

    return prefOptionObjTemplate.substitute(
        name=option.get("name", "Unknown"),
        value=objectValueForInPreference(option["value"], preference, context),
    )


# Generates all the setters to push default values to engine.
def generateLoadEngine(preferences):
    # Note: Engine preferences are available on all contexts, so we we will not gate them
    # with any macros. This was causing issues with availability in some static analysis.
    context = ""  # No specific context
    result = ""
    for preference in preferences:
        if not preference.enabled(context) or not preference.engine():
            continue
        result += generateLoadEnginePref(preference, context) + "\n"
    return result


# Generates setters to push default value to engine.
def generateLoadEnginePref(preference, context):
    prefOptionObjTemplate = Template(
        "    diamond::engine::preferences::${setter}(self.${getter});"
    )

    pKey = preference.key(context)
    return prefOptionObjTemplate.substitute(
        getter=pKey,
        setter="set" + upperCaseFirstChar(pKey),
    )


# Generates the CPP header for engine preferences.
def generateHeaderCpp(preferences):
    # Note: Engine preferences are available on all contexts, so we we will not gate them
    # with any macros. This was causing issues with availability in some static analysis.
    context = ""  # No specific context
    result = ""
    for preference in preferences:
        if not preference.enabled(context) or not preference.engine():
            continue
        result += generateHeaderCppPref(preference, context) + "\n"
    return result


# Returns the CPP header declarations for an engine preference.
def generateHeaderCppPref(preference, context):
    prefOptionObjTemplate = Template(
        "#pragma mark - ${name}\n"
        "${type} ${getter}(void);\n"
        "void ${setter}(const ${type} value);\n"
    )

    pKey = preference.key(context)
    return prefOptionObjTemplate.substitute(
        name=pKey,
        getter=pKey,
        setter="set" + upperCaseFirstChar(pKey),
        type=engineTypeForPreferenceType(preference.type(context)),
    )


# Generates the CPP implementation for engine preferences.
def generateImplCpp(preferences):
    # Note: Engine preferences are available on all contexts, so we we will not gate them
    # with any macros. This was causing issues with availability in some static analysis.
    context = ""  # No specific context
    result = ""
    for preference in preferences:
        if not preference.enabled(context) or not preference.engine():
            continue
        result += generateImplCppPref(preference, context) + "\n"
    return result


# Returns the CPP implementation for an engine preference.
def generateImplCppPref(preference, context):
    prefOptionObjTemplate = Template(
        "#pragma mark - ${name}\n"
        "static ${type} ${variable} = ${defaultValue};\n"
        "${type} ${getter}(void) {\n"
        "  return ${variable};\n"
        "};\n"
        "void ${setter}(const ${type} value) {\n"
        "  ${variable} = value;\n"
        "};\n"
    )

    pKey = preference.key(context)
    return prefOptionObjTemplate.substitute(
        name=pKey,
        getter=pKey,
        setter="set" + upperCaseFirstChar(pKey),
        variable=pKey + "_",
        defaultValue=engineDefaultValueForPreference(preference, context),
        type=engineTypeForPreferenceType(preference.type(context)),
    )


# Generates a string based method for updating the engine preferences.
def generateImplStringCpp(preferences):
    # Note: Engine preferences are available on all contexts, so we we will not gate them
    # with any macros. This was causing issues with availability in some static analysis.
    context = ""  # No specific context
    result = ""
    for preference in preferences:
        if not preference.enabled(context) or not preference.engine():
            continue
        if preference.type(CONTEXT_VIEWER) == "BOOL":
            result += generateImplStringCppPref(preference, context) + "\n"
    return result


# Returns the string based comparison for updating the engine preferences.
def generateImplStringCppPref(preference, context):
    prefOptionObjTemplate = Template(
        '  if(str == "${name}"){\n     ${variable} = value;\n     return true;\n  }\n'
    )

    pKey = preference.key(context)
    return prefOptionObjTemplate.substitute(
        name=pKey,
        variable=pKey + "_",
    )


def generateAndroidPreference(preference, context):
    # For engine preferences, we need to also sync with C++ preferences
    if preference.engine():
        prefTemplate = Template(
            "  var ${name}: ${type}\n"
            '    get() = prefs.get${type}("${name}", ${defaultValue})\n'
            "    set(value) {\n"
            '      prefs.edit().put${type}("${name}", value).apply()\n'
            "      try {\n"
            "        OrigamiPreferencesJNI.set${upperCaseName}(value)\n"
            "      } catch (e: UnsatisfiedLinkError) {\n"
            "        // JNI library might not be loaded yet\n"
            "      }\n"
            "    }\n"
        )
        pKey = preference.key(context)
        return prefTemplate.substitute(
            name=pKey,
            upperCaseName=upperCaseFirstChar(pKey),
            type=kotlinTypeForPreferenceType(preference.type(context)),
            defaultValue=kotlinValueForPreferenceValue(
                preference.defaultValue(context)
            ),
        )
    else:
        # Regular preferences without engine syncing
        prefTemplate = Template(
            "  var ${name}: ${type}\n"
            '    get() = prefs.get${type}("${name}", ${defaultValue})\n'
            '    set(value) = prefs.edit().put${type}("${name}", value).apply()\n'
        )
        pKey = preference.key(context)
        return prefTemplate.substitute(
            name=pKey,
            type=kotlinTypeForPreferenceType(preference.type(context)),
            defaultValue=kotlinValueForPreferenceValue(
                preference.defaultValue(context)
            ),
        )


def generateAndroidPreferences(preferences):
    result = ""
    for p in preferences:
        if (p.viewer() or p.engine()) and p.type(CONTEXT_VIEWER) == "BOOL":
            result += generateAndroidPreference(p, CONTEXT_VIEWER) + "\n"
    return result


def kotlinTypeForPreferenceType(preferenceType):
    if preferenceType == "BOOL":
        return "Boolean"
    elif preferenceType == "NSUInteger":
        return "Long"
    elif preferenceType == "NSInteger":
        return "Int"
    return None


def kotlinValueForPreferenceValue(preferenceValue):
    if preferenceValue is None:
        return "null"
    elif preferenceValue == "@YES":
        return "true"
    elif preferenceValue == "@NO":
        return "false"
    return preferenceValue


def generateAndroidPreferenceObjects(preferences):
    result = "    return listOf(\n"

    for p in preferences:
        if (p.viewer() or p.engine()) and p.type(CONTEXT_VIEWER) == "BOOL":
            # Only generate preferences for supported types
            pType = p.type(CONTEXT_VIEWER)
            kotlinType = kotlinTypeForPreferenceType(pType)
            if kotlinType is not None:
                pKey = p.key(CONTEXT_VIEWER)
                pKind = p.kind(CONTEXT_VIEWER).replace("DEPreferenceKind", "")

                result += f"""        OrigamiPreference(
            name = "{p.name(CONTEXT_VIEWER)}",
            description = "{p.description(CONTEXT_VIEWER)}",
            key = "{pKey}",
            kind = OrigamiPreferenceKind.{pKind.upper()},
            type = OrigamiPreferenceType.{kotlinTypeToPreferenceType(kotlinType)},
            defaultValue = {kotlinValueForPreferenceValue(p.defaultValue(CONTEXT_VIEWER))},
            restartRequired = {"true" if p.restartRequired(CONTEXT_VIEWER) else "false"},
            windowCategory = {kotlinStringOrNull(p.windowCategory(CONTEXT_VIEWER))},
            windowSection = {kotlinStringOrNull(p.windowSection(CONTEXT_VIEWER))},
            windowDebugOnly = {"true" if p.windowDebugOnly(CONTEXT_VIEWER) else "false"},
            windowInternalOnly = {"true" if p.windowInternalOnly(CONTEXT_VIEWER) else "false"}
        ),\n"""

    result += "    )"
    return result


def kotlinStringOrNull(value):
    if value == "nil":
        return "null"
    # Remove the @ character from Objective-C string literals for Kotlin
    if value and value.startswith("@"):
        return value[1:]
    return value


def kotlinTypeToPreferenceType(kotlinType):
    if kotlinType == "Boolean":
        return "BOOLEAN"
    elif kotlinType == "Long":
        return "UNSIGNED_INTEGER"
    elif kotlinType == "Int":
        return "INTEGER"
    return "OTHER"


def generateAndroidLoadEngine(preferences):
    # Note: Engine preferences are available on all contexts, so we will not gate them
    # with any macros. This is similar to the Objective-C implementation.
    context = CONTEXT_VIEWER  # Use viewer context for Android
    result = ""
    for preference in preferences:
        if (preference.engine()) and preference.type(context) == "BOOL":
            result += generateAndroidLoadEnginePref(preference, context) + "\n"
    return result


def generateAndroidLoadEnginePref(preference, context):
    prefTemplate = Template(
        "    // Set ${name} preference in C++ engine\n"
        "    try {\n"
        "      OrigamiPreferencesJNI.set${upperCaseName}(${getter})\n"
        "    } catch (e: UnsatisfiedLinkError) {\n"
        "      // JNI library might not be loaded yet during initialization\n"
        "    }"
    )

    pKey = preference.key(context)
    return prefTemplate.substitute(
        name=pKey,
        upperCaseName=upperCaseFirstChar(pKey),
        getter=pKey,
    )


def generateAndroidJniHMethods(preferences):
    """Generate JNI method declarations for the Kotlin JNI bridge class."""
    context = CONTEXT_VIEWER  # Use viewer context for Android
    result = ""
    for preference in preferences:
        if (preference.engine()) and preference.type(context) == "BOOL":
            pKey = preference.key(context)
            pType = preference.type(context)

            methodTemplate = Template(
                "  /** Sets the ${name} preference in C++ */\n"
                "   static void set${upperCaseName}(bool v);\n"
            )

            result += methodTemplate.substitute(
                name=pKey,
                upperCaseName=upperCaseFirstChar(pKey),
            )

    return result


def generateAndroidJniImplementations(preferences):
    """Generate JNI method implementations for the C++ JNI bridge."""
    context = CONTEXT_VIEWER  # Use viewer context for Android
    result = ""
    for preference in preferences:
        if (preference.engine()) and preference.type(context) == "BOOL":
            pKey = preference.key(context)
            pType = preference.type(context)

            implTemplate = Template(
                "void OrigamiPreferencesJNI::set${upperCaseName}(bool value) {\n"
                "  diamond::engine::preferences::set${upperCaseName}(value);\n"
                "}\n"
            )

            result += implTemplate.substitute(
                upperCaseName=upperCaseFirstChar(pKey),
            )

    return result


# Returns the type for use in the engine or None if not supported.
def engineTypeForPreferenceType(pType):
    if pType == "BOOL":
        return "bool"
    elif pType == "NSUInteger":
        return "unsigned long"
    return None


# Returns the type for use in the engine or None if not supported.
def engineDefaultValueForPreference(preference, context):
    # Note: The default should be overwritten on load by our apps, but that does not happen in
    # tests, so set the default static value to the default value so tests use the default.
    pType = preference.type(context)
    if pType == "BOOL":
        return (
            "true"
            if pref(preference.config(), "default", None, context) == "YES"
            else "false"
        )
    elif pType == "NSUInteger":
        return pref(preference.config(), "default", 0, context)
    return None


# Generate the preference files from the templates using the source JSON.
def generate(
    jsonFilesDir,
    headerTemplateFile,
    implTemplateFile,
    androidTemplateFile,
    outputDirectory,
):
    # Load config from JSON files and validate
    preferenceConfigs = []
    for jsonFile in os.listdir(jsonFilesDir):
        jsonFilePath = os.path.join(jsonFilesDir, jsonFile)
        with open(jsonFilePath) as f:
            preferenceConfig = json.load(f)
            if "key" in preferenceConfig:
                print(
                    'Preference json file should not define key "key". File name is the key.'
                )
                sys.exit(2)
            jsonFileName = os.path.basename(jsonFile)
            preferenceConfig["key"] = os.path.splitext(jsonFileName)[0]
            preferenceConfigs.append(preferenceConfig)
    validatePreferenceConfigs(preferenceConfigs)

    # Generate preferences from configs
    preferences = [
        Preference(preferenceConfig) for preferenceConfig in preferenceConfigs
    ]

    # Compute all the codegen substitutions
    substitutions = {
        "__CODEGEN_SIGNATURE__": "// @" + "generated",
        "__CODEGEN_HEADER_FWD_DECLS__": generateHeaderForwardDeclarations(preferences),
        "__CODEGEN_HEADER_CONSTANTS__": generateHeaderConstants(preferences),
        "__CODEGEN_IMPL_STORAGE__": generateImplStorage(preferences),
        "__CODEGEN_IMPL_LOAD_PREFS__": generateImplLoadPrefs(preferences),
        "__CODEGEN_HEADER_PROPS__": generateHeaderProperties(preferences),
        "__CODEGEN_IMPL_CONSTANTS__": generateImplConstants(preferences),
        "__CODEGEN_IMPL_PROPS__": generateImplProperties(preferences),
        "__CODEGEN_IMPL_PREF_OBJS__": generateImplPrefObjects(preferences),
        "__DYNAMIC_PROPERTIES__": generateDynamicPreferences(preferences),
        "__CODEGEN_IMPL_LOAD_ENGINE__": generateLoadEngine(preferences),
        "__CODEGEN_IMPL_CPP__": generateImplCpp(preferences),
        "__CODEGEN_IMPL_CPP_STRING_PREFS__": generateImplStringCpp(preferences),
        "__CODEGEN_HEADER_CPP__": generateHeaderCpp(preferences),
        "__CODEGEN_ANDROID_PREFS__": generateAndroidPreferences(preferences),
        "__CODEGEN_ANDROID_PREF_OBJECTS__": generateAndroidPreferenceObjects(
            preferences
        ),
        "__CODEGEN_ANDROID_LOAD_ENGINE__": generateAndroidLoadEngine(preferences),
        "__CODEGEN_ANDROID_JNI_HEADER_METHODS__": generateAndroidJniHMethods(
            preferences
        ),
        "__CODEGEN_ANDROID_JNI_IMPLEMENTATIONS__": generateAndroidJniImplementations(
            preferences
        ),
    }

    # Generate all the files
    for templateFile in [headerTemplateFile, implTemplateFile, androidTemplateFile]:
        # Skip None template files
        if templateFile is None:
            continue

        # Grab the file name and remove the template extension
        outputFileName = os.path.basename(templateFile).replace(".template", "")

        # Load the template file
        with open(templateFile) as f:
            template = Template(f.read())

        # Perform substitutions
        generatedFile = template.substitute(substitutions)

        # Write to destination
        os.makedirs(outputDirectory, exist_ok=True)
        destinationFile = outputDirectory + "/" + outputFileName
        with open(destinationFile, "wb") as f:
            f.write(generatedFile.encode("utf-8"))


# Print the usage information.
def usage():
    print(
        "generate.py "
        "--json <config> "
        "--header <DEPreferencesBase.h.template> "
        "--impl <DEPreferencesBase.mm.template> "
        "--android <OrigamiPublicPreferences.kt.template> "
        "[--android-jni-h <OrigamiPreferencesJNI.h.template>] "
        "[--android-jni-cpp <OrigamiPreferencesJNI.cpp.template>] "
        "--output <outputDirectory>"
    )


def main(argv):
    # process arguments to get type and output
    try:
        opts, args = getopt.getopt(
            argv,
            "j:o:h:i:a:",
            [
                "json=",
                "output=",
                "header=",
                "impl=",
                "android=",
                "android-jni-h=",
                "android-jni-cpp=",
            ],
        )
    except getopt.GetoptError:
        usage()
        sys.exit(2)

    # Set defaults
    dir = os.path.dirname(os.path.realpath(__file__))
    outputDirectory = None
    jsonFilesDir = os.path.join(dir, "config")
    headerTemplateFile = os.path.join(dir, "DEPreferencesBase.h.template")
    implTemplateFile = os.path.join(dir, "DEPreferencesBase.mm.template")
    androidTemplateFile = os.path.join(dir, "OrigamiPublicPreferences.kt.template")
    androidJniCppTemplateFile = os.path.join(dir, "OrigamiPreferencesJNI.cpp.template")
    androidJniHTemplateFile = os.path.join(dir, "OrigamiPreferencesJNI.h.template")

    # Track which platforms to generate for
    generate_objc = True
    generate_android = True

    # Load options
    for opt, arg in opts:
        if opt in ("--output"):
            outputDirectory = arg
        elif opt in ("--json"):
            jsonFilesDir = arg
        elif opt in ("--header"):
            headerTemplateFile = arg
        elif opt in ("--impl"):
            implTemplateFile = arg
            generate_android = False
        elif opt in ("--android"):
            androidTemplateFile = arg
            # If --android is explicitly specified, only generate Android files
            generate_objc = False
        elif opt in ("--android-jni-h"):
            androidJniHTemplateFile = arg
        elif opt in ("--android-jni-cpp"):
            androidJniCppTemplateFile = arg

    if not jsonFilesDir or not outputDirectory:
        usage()
        sys.exit()

    # Validate that we have the necessary template files for the platforms we're generating for
    if generate_objc and (not headerTemplateFile or not implTemplateFile):
        usage()
        sys.exit()

    if generate_android and not androidTemplateFile:
        usage()
        sys.exit()

    # Generate the appropriate files based on the options
    if generate_objc:
        generate(
            jsonFilesDir,
            headerTemplateFile,
            implTemplateFile,
            None,  # Don't generate Android files
            outputDirectory,
        )

    if generate_android:
        # Generate the main Android preferences file
        generate(
            jsonFilesDir,
            None,  # Don't generate header files
            None,  # Don't generate implementation files
            androidTemplateFile,
            outputDirectory,
        )

        # Generate the JNI C++ file
        generate(
            jsonFilesDir,
            None,  # Don't generate header files
            None,  # Don't generate implementation files
            androidJniCppTemplateFile,
            outputDirectory + "/jni",
        )

        # Generate the JNI H file
        generate(
            jsonFilesDir,
            None,  # Don't generate header files
            None,  # Don't generate implementation files
            androidJniHTemplateFile,
            outputDirectory + "/jni",
        )


if __name__ == "__main__":
    main(sys.argv[1:])
