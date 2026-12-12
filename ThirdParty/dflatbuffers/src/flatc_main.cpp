// Modified by Meta Platforms, Inc. and affiliates for Origami Studio from
// google/flatbuffers 06c5c7ed (2.0.8): the namespace and include directory are
// renamed to dflatbuffers.

/*
 * Copyright 2017 Google Inc. All rights reserved.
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

#include <cstdio>
#include <memory>

#include "bfbs_gen_lua.h"
#include "dflatbuffers/base.h"
#include "dflatbuffers/flatc.h"
#include "dflatbuffers/util.h"

static const char *g_program_name = nullptr;

static void Warn(const dflatbuffers::FlatCompiler *flatc,
                 const std::string &warn, bool show_exe_name) {
  (void)flatc;
  if (show_exe_name) { printf("%s: ", g_program_name); }
  fprintf(stderr, "\nwarning:\n  %s\n\n", warn.c_str());
}

static void Error(const dflatbuffers::FlatCompiler *flatc,
                  const std::string &err, bool usage, bool show_exe_name) {
  if (show_exe_name) { printf("%s: ", g_program_name); }
  if (usage && flatc) {
    fprintf(stderr, "%s\n", flatc->GetShortUsageString(g_program_name).c_str());
  }
  fprintf(stderr, "\nerror:\n  %s\n\n", err.c_str());
  exit(1);
}

namespace dflatbuffers {
void LogCompilerWarn(const std::string &warn) {
  Warn(static_cast<const dflatbuffers::FlatCompiler *>(nullptr), warn, true);
}
void LogCompilerError(const std::string &err) {
  Error(static_cast<const dflatbuffers::FlatCompiler *>(nullptr), err, false,
        true);
}
}  // namespace dflatbuffers

int main(int argc, const char *argv[]) {
  // Prevent Appveyor-CI hangs.
  dflatbuffers::SetupDefaultCRTReportMode();

  const std::string dflatbuffers_version(dflatbuffers::FLATBUFFERS_VERSION());

  std::unique_ptr<dflatbuffers::BfbsGenerator> bfbs_gen_lua =
      dflatbuffers::NewLuaBfbsGenerator(dflatbuffers_version);

  g_program_name = argv[0];

  const dflatbuffers::FlatCompiler::Generator generators[] = {
    { dflatbuffers::GenerateBinary, "binary", false, nullptr,
      dflatbuffers::IDLOptions::kBinary,
      dflatbuffers::FlatCOption{
          "b", "binary", "",
          "Generate wire format binaries for any data definitions" },
      dflatbuffers::BinaryMakeRule, nullptr, nullptr },
    { dflatbuffers::GenerateTextFile, "text", false, nullptr,
      dflatbuffers::IDLOptions::kJson,
      dflatbuffers::FlatCOption{
          "t", "json", "", "Generate text output for any data definitions" },

      dflatbuffers::TextMakeRule, nullptr, nullptr },
    { dflatbuffers::GenerateCPP, "C++", true, dflatbuffers::GenerateCppGRPC,
      dflatbuffers::IDLOptions::kCpp,
      dflatbuffers::FlatCOption{ "c", "cpp", "",
                                "Generate C++ headers for tables/structs" },
      dflatbuffers::CPPMakeRule, nullptr, nullptr },
    { dflatbuffers::GenerateGo, "Go", true, dflatbuffers::GenerateGoGRPC,
      dflatbuffers::IDLOptions::kGo,
      dflatbuffers::FlatCOption{ "g", "go", "",
                                "Generate Go files for tables/structs" },
      nullptr, nullptr, nullptr },
    { dflatbuffers::GenerateJava, "Java", true, dflatbuffers::GenerateJavaGRPC,
      dflatbuffers::IDLOptions::kJava,
      dflatbuffers::FlatCOption{ "j", "java", "",
                                "Generate Java classes for tables/structs" },
      dflatbuffers::JavaMakeRule, nullptr, nullptr },
    { dflatbuffers::GenerateDart, "Dart", true, nullptr,
      dflatbuffers::IDLOptions::kDart,
      dflatbuffers::FlatCOption{ "d", "dart", "",
                                "Generate Dart classes for tables/structs" },
      dflatbuffers::DartMakeRule, nullptr, nullptr },
    { dflatbuffers::GenerateTS, "TypeScript", true, dflatbuffers::GenerateTSGRPC,
      dflatbuffers::IDLOptions::kTs,
      dflatbuffers::FlatCOption{ "T", "ts", "",
                                "Generate TypeScript code for tables/structs" },
      dflatbuffers::TSMakeRule, nullptr, nullptr },
    { dflatbuffers::GenerateCSharp, "C#", true, nullptr,
      dflatbuffers::IDLOptions::kCSharp,
      dflatbuffers::FlatCOption{ "n", "csharp", "",
                                "Generate C# classes for tables/structs" },
      dflatbuffers::CSharpMakeRule, nullptr, nullptr },
    { dflatbuffers::GeneratePython, "Python", true,
      dflatbuffers::GeneratePythonGRPC, dflatbuffers::IDLOptions::kPython,
      dflatbuffers::FlatCOption{ "p", "python", "",
                                "Generate Python files for tables/structs" },
      nullptr, nullptr, nullptr },
    { dflatbuffers::GenerateLobster, "Lobster", true, nullptr,
      dflatbuffers::IDLOptions::kLobster,
      dflatbuffers::FlatCOption{ "", "lobster", "",
                                "Generate Lobster files for tables/structs" },
      nullptr, nullptr, nullptr },
    { dflatbuffers::GenerateLua, "Lua", true, nullptr,
      dflatbuffers::IDLOptions::kLua,
      dflatbuffers::FlatCOption{ "l", "lua", "",
                                "Generate Lua files for tables/structs" },
      nullptr, bfbs_gen_lua.get(), nullptr },
    { dflatbuffers::GenerateRust, "Rust", true, nullptr,
      dflatbuffers::IDLOptions::kRust,
      dflatbuffers::FlatCOption{ "r", "rust", "",
                                "Generate Rust files for tables/structs" },
      dflatbuffers::RustMakeRule, nullptr,
      dflatbuffers::GenerateRustModuleRootFile },
    { dflatbuffers::GeneratePhp, "PHP", true, nullptr,
      dflatbuffers::IDLOptions::kPhp,
      dflatbuffers::FlatCOption{ "", "php", "",
                                "Generate PHP files for tables/structs" },
      nullptr, nullptr, nullptr },
    { dflatbuffers::GenerateKotlin, "Kotlin", true, nullptr,
      dflatbuffers::IDLOptions::kKotlin,
      dflatbuffers::FlatCOption{ "", "kotlin", "",
                                "Generate Kotlin classes for tables/structs" },
      nullptr, nullptr, nullptr },
    { dflatbuffers::GenerateJsonSchema, "JsonSchema", true, nullptr,
      dflatbuffers::IDLOptions::kJsonSchema,
      dflatbuffers::FlatCOption{ "", "jsonschema", "", "Generate Json schema" },
      nullptr, nullptr, nullptr },
    { dflatbuffers::GenerateSwift, "swift", true, dflatbuffers::GenerateSwiftGRPC,
      dflatbuffers::IDLOptions::kSwift,
      dflatbuffers::FlatCOption{ "", "swift", "",
                                "Generate Swift files for tables/structs" },
      nullptr, nullptr, nullptr },
  };

  dflatbuffers::FlatCompiler::InitParams params;
  params.generators = generators;
  params.num_generators = sizeof(generators) / sizeof(generators[0]);
  params.warn_fn = Warn;
  params.error_fn = Error;

  dflatbuffers::FlatCompiler flatc(params);
  return flatc.Compile(argc, argv);
}
