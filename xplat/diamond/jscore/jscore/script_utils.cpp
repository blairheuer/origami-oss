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

#include "script_utils.h"

#include <algorithm>
#include <cctype>

#include <ostream>
#include <set>
#include <sstream>
#include <utility>

#include <diamond/utils/string.h>
#include <hermes/AST/Config.h>
#include <hermes/Parser/JSParser.h>

using namespace hermes;
using namespace hermes::parser;

namespace diamond::js {
namespace script_utils {
enum class TokenType {
  IMPORT,
  EXPORT,
};

namespace {
struct Token {
  TokenType type = TokenType::IMPORT;
  long start = 0;
  long end = 0;

  bool operator<(const Token& other) const {
    return start > other.start;
  }
};
} // namespace

namespace {
bool isIdentifierCharacter(char character) {
  const auto value = static_cast<unsigned char>(character);
  return std::isalnum(value) || character == '_' || character == '$';
}

size_t skipWhitespace(const std::string& script, size_t position) {
  while (position < script.size() &&
         std::isspace(static_cast<unsigned char>(script[position]))) {
    ++position;
  }
  return position;
}

size_t trimWhitespace(const std::string& script, size_t end) {
  while (end > 0 && std::isspace(static_cast<unsigned char>(script[end - 1]))) {
    --end;
  }
  return end;
}

bool startsWithKeyword(
    const std::string& script,
    size_t position,
    const char* keyword,
    size_t length) {
  return position + length <= script.size() &&
      script.compare(position, length, keyword) == 0 &&
      (position + length == script.size() ||
       !isIdentifierCharacter(script[position + length]));
}

size_t importEnd(const std::string& script, size_t start) {
  size_t position = skipWhitespace(script, start + 6);
  if (position < script.size() &&
      (script[position] == '(' || script[position] == '.')) {
    return std::string::npos;
  }

  bool foundModulePath = false;
  while (position < script.size()) {
    const char character = script[position];
    if (character == '\'' || character == '"') {
      const char quote = character;
      ++position;
      while (position < script.size()) {
        if (script[position] == '\\') {
          position += std::min<size_t>(2, script.size() - position);
        } else if (script[position] == quote) {
          ++position;
          foundModulePath = true;
          break;
        } else {
          ++position;
        }
      }
      continue;
    }
    if (foundModulePath && character == ';') {
      return position + 1;
    }
    if (foundModulePath && (character == '\n' || character == '\r')) {
      return position;
    }
    ++position;
  }
  return foundModulePath ? position : std::string::npos;
}

class LegacyScriptProcessor {
  std::set<script_utils::Token> tokens_;

 public:
  std::string processedScript(const std::string& script) {
    if (tokens_.empty()) {
      return script;
    }
    auto finalScript = script;
    for (const auto& token : tokens_) {
      if (token.type == script_utils::TokenType::EXPORT) {
        finalScript.replace(token.start, token.end - token.start, "return ");
      } else {
        finalScript.erase(token.start, token.end - token.start);
      }
    }

    return string::ltrim(finalScript);
  }

  void collectTokens(const std::string& script) {
    size_t position = skipWhitespace(script, 0);
    while (startsWithKeyword(script, position, "import", 6)) {
      const size_t end = importEnd(script, position);
      if (end == std::string::npos) {
        break;
      }
      tokens_.insert(
          {.type = script_utils::TokenType::IMPORT,
           .start = static_cast<long>(position),
           .end = static_cast<long>(end)});
      position = skipWhitespace(script, end);
    }

    size_t end = trimWhitespace(script, script.size());
    if (end > 0 && script[end - 1] == ';') {
      end = trimWhitespace(script, end - 1);
    }
    const size_t identifierEnd = end;
    while (end > 0 && isIdentifierCharacter(script[end - 1])) {
      --end;
    }
    if (end == identifierEnd) {
      return;
    }

    const size_t identifierStart = end;
    end = trimWhitespace(script, end);
    if (end < 7 || script.compare(end - 7, 7, "default") != 0 ||
        (end > 7 && isIdentifierCharacter(script[end - 8]))) {
      return;
    }

    end = trimWhitespace(script, end - 7);
    if (end < 6 || script.compare(end - 6, 6, "export") != 0 ||
        (end > 6 && isIdentifierCharacter(script[end - 7]))) {
      return;
    }

    tokens_.insert(
        {.type = script_utils::TokenType::EXPORT,
         .start = static_cast<long>(end - 6),
         .end = static_cast<long>(identifierStart)});
  }
};
} // namespace
} // namespace script_utils

const std::string prepareScript(
    const std::string& script,
    std::string& error_out) {
  // Needed to be able to convert from and to void* to pass to the diagnostics
  // handler as context.
  class StreamWrapper {
   public:
    std::stringstream s;
  };

  auto configureDiagnostics = [](Context& context, StreamWrapper* stream) {
    context.getSourceErrorManager().setDiagHandler(
        [](const llvh::SMDiagnostic& diag, void* ctx) {
          StreamWrapper* wrapper = static_cast<StreamWrapper*>(ctx);
          if (diag.getKind() == llvh::SourceMgr::DiagKind::DK_Error) {
            wrapper->s << "Error at: " << diag.getLineNo() << ":"
                       << diag.getColumnNo() << " " << diag.getMessage().str()
                       << std::endl;
          }
        },
        static_cast<void*>(stream));
  };

  Context context;
  context.setAllowReturnOutsideFunction(true);
  StreamWrapper stream;
  configureDiagnostics(context, &stream);

  JSParser parser(context, script);
  auto parsed = parser.parse();

  if (parsed.hasValue()) {
    script_utils::LegacyScriptProcessor processor;
    processor.collectTokens(script);

    return processor.processedScript(script);
  }

  // Current-format patches are valid once wrapped in the IIFE in which they
  // execute. Parsing that form avoids relying on Hermes' platform-dependent
  // handling of top-level return statements.
  Context wrappedContext;
  StreamWrapper wrappedStream;
  configureDiagnostics(wrappedContext, &wrappedStream);
  const std::string wrappedScript = wrapInIIFE(script);
  JSParser wrappedParser(wrappedContext, wrappedScript);
  if (wrappedParser.parse().hasValue()) {
    return script;
  }

  error_out = "Unable to parse expression:\n" + stream.s.str();
  return "";
}

const std::string wrapInIIFE(const std::string& script) {
  return "(function() {\n" + script + "\n})();";
}
} // namespace diamond::js
