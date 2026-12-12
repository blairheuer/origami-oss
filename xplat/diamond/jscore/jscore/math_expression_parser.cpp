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

#include "math_expression_parser.h"

#include <algorithm>
#include <set>
#include <utility>

#include <hermes/AST/Config.h>
#include <hermes/AST/ESTree.h>
#include <hermes/AST/ESTreeJSONDumper.h>
#include <hermes/AST/RecursiveVisitor.h>
#include <hermes/Parser/JSParser.h>
#include <hermes/Sema/SemContext.h>
#include <hermes/Sema/SemResolve.h>

using namespace hermes;
using namespace hermes::parser;
using namespace hermes::ESTree;

namespace diamond::js {
// This is a private namespace used only for this file
// it declares some structures, classes and enums that are only meant to be used
// here.
namespace math_expression {
// Basic Enum to categorize our tokens in either input or outputs
// There's a the case for anonymous outputs for the ones that are not explicitly
// declared by the user.
enum class TokenType {
  OUTPUT,
  INPUT,
  ANONYMOUS_OUTPUT,
};

namespace {
struct Token {
  std::string identifier;
  TokenType type = TokenType::OUTPUT;
  int index = 0;
  long start = 0;
  long end = 0;

  static Token locationFromNode(Node* node, SourceErrorManager* sm) {
    SMRange rng = node->getSourceRange();
    const auto* buffer = sm->findBufferForLoc(rng.Start);
    if (!buffer) {
      return {};
    }
    const char* bufStart = buffer->getBufferStart();
    return {
        .start = rng.Start.getPointer() - bufStart,
        .end = rng.End.getPointer() - bufStart};
  }

  // Important operator as we need to use it in a set which orders its elements.
  bool operator<(const Token& other) const {
    if (start == other.start) {
      return TokenType::ANONYMOUS_OUTPUT == type &&
          TokenType::ANONYMOUS_OUTPUT != other.type;
    }
    return start < other.start;
  }
};
} // namespace

/// This class has the main functionality for the Math Expression Parser.
/// It is used to traverse the AST Tree from the JS expression and find out the
/// inputs/outputs and also provides certain validation that the script can be
/// used as a MathExpression It needs the parsed input to be already valid
/// regular JS expression.
namespace {
class MathExpressionVisitor {
  SourceErrorManager* sm_;
  bool valid_;
  // We need this as a set so we can have the replacements orderer.
  // The order is important because we have for example: "a * Math.sin(a)"
  // We cannot just do a find & replace of all a's so we keep the location of
  // the token [start, end] if we update the expression in the wrong order the
  // locations would be messed up and incorrect but if we process them in
  // reverse order we're fine.
  std::set<math_expression::Token> identifierTokens_;
  std::vector<std::string> inputTokens_;
  std::vector<std::string> outputTokens_;
  std::vector<math_expression::Token> expressionStatements_;
  std::string error_;
  int statementCount_;
  int operationCount_;

 public:
  explicit MathExpressionVisitor(SourceErrorManager* sm)
      : sm_(sm), valid_(true), statementCount_(0), operationCount_(0) {}

  bool isValid() const {
    return valid_ && operationCount_ > 0;
  }

  std::string replaceInputsOutputs(const std::string& exp) {
    std::string expression = exp;

    // Add any remaining expressionStatements, those would be the anonymous
    // (unamed) outputs. we need to process them in order too so that's why we
    // add it at the end to the list of tokens.
    identifierTokens_.insert(
        expressionStatements_.begin(), expressionStatements_.end());

    for (auto tokenIt = identifierTokens_.rbegin();
         tokenIt != identifierTokens_.rend();
         tokenIt++) {
      switch (tokenIt->type) {
        case TokenType::INPUT:
          expression.replace(
              tokenIt->start,
              tokenIt->end - tokenIt->start,
              "inputValues[" + std::to_string(tokenIt->index) + "]");
          break;
        case TokenType::ANONYMOUS_OUTPUT:
          expression.insert(
              tokenIt->start,
              "outputValues[" + std::to_string(tokenIt->index) +
                  "][loopIndex] = ");
          break;
        case TokenType::OUTPUT:
          expression.replace(
              tokenIt->start,
              tokenIt->end - tokenIt->start,
              "outputValues[" + std::to_string(tokenIt->index) +
                  "][loopIndex]");
          break;
      }
    }

    return expression;
  }

  std::vector<std::string> inputNames() {
    return inputTokens_;
  }

  std::vector<std::string> outputNames() {
    return outputTokens_;
  }

  bool start(Node* rootNode) {
    visitESTreeNodeNoReplace(*this, rootNode);
    // If operationCount is 0 then we just have a variable or a literal, which
    // is not invalid per se but doesn't do anything so we don't allow it
    if (operationCount_ == 0) {
      error_ =
          "A single constant/variable is pointless and thus not allowed. Use a splitter instead.";
    }
    return isValid();
  }

  // These methods are required as part of the "interface" for the visitor, but
  // since it's not a proper virtual class, these do not require the override
  // keyword.
  bool incRecursionDepth(Node* n) {
    return true;
  }

  void decRecursionDepth() {}

#pragma mark - Visit methods

  void visit(Node* node) {
    visitESTreeChildren(*this, node);
  }

  void visit(ProgramNode* node) {
    visitESTreeChildren(*this, node);
  }

  void visit(ExpressionStatementNode* node) {
    math_expression::Token token = Token::locationFromNode(node, sm_);
    token.index = statementCount_;
    token.type = TokenType::ANONYMOUS_OUTPUT;

    // For every Expression statement we create a placeholder for an anonymous
    // output Later it can be replaced with an actual
    expressionStatements_.push_back(token);
    outputTokens_.emplace_back("");

    statementCount_ += 1;
    visitESTreeChildren(*this, node);
  }

  void visit(FunctionDeclarationNode* funcDecl) {
    error_ = "Function declarations are not allowed inside a math expression.";
    valid_ = false;
  }

  void visit(IfStatementNode* node) {
    error_ = "You are not allowed to use if-statements.";
    valid_ = false;
  }

  void visit(WhileStatementNode* node) {
    error_ = "You are not allowed to use while-statements.";
    valid_ = false;
  }

  void visit(SwitchStatementNode* node) {
    error_ = "You are not allowed to use switch-statements.";
    valid_ = false;
  }

  void visit(ForStatementNode* node) {
    error_ = "You are not allowed to use for-statements.";
    valid_ = false;
  }

  void visit(IdentifierNode* identifier, Node* parent) {
    // A lone identifier without even an expression is probably not possible in
    // the tree but bail in case that happens.
    if (!parent) {
      return;
    }

    // If the identifier comes from an assignment statement
    if (auto* assign = llvh::dyn_cast<AssignmentExpressionNode>(parent)) {
      // If this identifier is the left side then is an output.
      if (assign->_left == identifier) {
        math_expression::Token token = Token::locationFromNode(identifier, sm_);
        token.identifier = identifier->_name->str();
        token.type = TokenType::OUTPUT;

        // Since it is an explicitly declared output it has a name, so we have
        // to make sure to remove the placeholder we created for the ouput in
        // case it was implicit.
        const auto removeIt = std::remove_if(
            expressionStatements_.begin(),
            expressionStatements_.end(),
            [token](const Token& x) {
              return (token.start >= x.start && token.end <= x.end);
            });

        token.index = removeIt->index;
        // Also remove the placeholder from the outputTokens
        outputTokens_[outputTokens_.size() - 1] = identifier->_name->str();
        identifierTokens_.insert(token);

        expressionStatements_.erase(removeIt, expressionStatements_.end());
        return;
      }
    } else if (llvh::dyn_cast<MemberExpressionNode>(parent)) {
      // Identifiers that come from a member expression node are basically
      // properties so we should not count them as inputs/outputs
      return;
    } else if (auto* exp = llvh::dyn_cast<CallExpressionNode>(parent)) {
      // Identifiers that come from a call expression are either the name of a
      // method or the arguments. In case is the former, we need to avoid
      // processing it as an input
      if (exp->_callee == identifier) {
        return;
      } // otherwise is an argument so keep going.
    }

    // If we get here we need to process the identifier as an input.
    math_expression::Token input = Token::locationFromNode(identifier, sm_);
    input.identifier = identifier->_name->str();
    input.type = TokenType::INPUT;

    // If the input token has already been used find out its proper index
    // for example if you have an expression like: "c = a*a" we need to avoid
    // creating two inputs for a
    auto it = std::find(
        inputTokens_.begin(), inputTokens_.end(), identifier->_name->str());
    if (it == inputTokens_.end()) {
      input.index = inputTokens_.size();
      inputTokens_.push_back(identifier->_name->str());
    } else {
      input.index = it - inputTokens_.begin();
    }
    identifierTokens_.insert(input);
  }

  void visit(CallExpressionNode* call) {
    operationCount_++;
    visitESTreeChildren(*this, call);
  }

  void visit(BinaryExpressionNode* bin) {
    operationCount_++;
    visitESTreeChildren(*this, bin);
  }

  void visit(VariableDeclaratorNode* varDecl, Node* parent) {
    error_ = "You are not allowed to declare variables in a math expression.";
    valid_ = false;
  }

  void visit(AssignmentExpressionNode* assignment, Node* parent) {
    operationCount_++;

    auto list = linearizeRight(assignment, {"="});
    for (auto* e : list) {
      visitESTreeNode(*this, e->_left, e);
    }
    visitESTreeNode(*this, list.back()->_right, list.back());
  }

  void visit(ArrayExpressionNode* node) {
    operationCount_++;
    visitESTreeChildren(*this, node);
  }

  void visit(UnaryExpressionNode* unaryExpr) {
    operationCount_++;
    visitESTreeChildren(*this, unaryExpr);
  }

  void visit(UpdateExpressionNode* node) {
    operationCount_++;
    visitESTreeChildren(*this, node);
  }
};
} // namespace
} // namespace math_expression

MathExpressionParser::MathExpressionParser(const std::string& expression)
    : expression_(expression) {
  valid_ = false;
  Context context;
  JSParser parser(context, expression);
  auto parsed = parser.parse();

  if (!parsed.hasValue()) {
    error_ = "Unable to parse expression";
    return;
  }
  hermes::sema::SemContext semCtx{context};
  if (!hermes::sema::resolveASTForParser(context, semCtx, *parsed)) {
    error_ = "Invalid JS Expression";
    return;
  }

  math_expression::MathExpressionVisitor v(&context.getSourceErrorManager());
  v.start(*parsed);

  valid_ = v.isValid();
  if (valid_) {
    parsedExpression_ = v.replaceInputsOutputs(expression);
    inputNames_ = v.inputNames();
    outputNames_ = v.outputNames();
  }
}

const std::string& MathExpressionParser::parsedExpression() const {
  return parsedExpression_;
}

bool MathExpressionParser::isValid() const {
  return valid_;
}

std::string MathExpressionParser::script() const {
  std::string code;
  // This section is not needed for our current JS Runtime, but to it also
  // doesn't affect it. In order to maintain backwards compatibility we're
  // adding it.
  code +=
      R"(import {Patch, PatchInput, PatchOutput} from 'core'; import types from 'types'; import _expressionEval from 'expression-eval';)";
  code += "var patch = new Patch(); patch.loopAware = true;\n";

  // Inputs:
  code += "patch.inputs = [";
  for (const auto& name : inputNames()) {
    code += "\n\tnew PatchInput(\"" + name + "\", [0,0]),";
  }
  // Remove the last ','
  code.pop_back();
  code += "\n];\n";

  // Outputs:
  code += "patch.outputs = [";
  for (const auto& name : outputNames()) {
    code += "\n\tnew PatchOutput(\"" + name + "\", [0,0]),";
  }
  // Remove the last ','
  code.pop_back();
  code += "\n];\n";

  // Body function
  code += "patch.evaluate = function() {\n";
  code +=
      "\t_expressionEval(patch, function(inputValues, outputValues, loopIndex) {" +
      parsedExpression() + ";});\n";
  code += "\n};";

  // This is also different in for the new JS version but we keep this for
  // backwards compatibility same as with imports.
  code += "export default patch;";
  return code;
}

const std::string& MathExpressionParser::errorDescription() const {
  return error_;
}

const std::vector<std::string>& MathExpressionParser::inputNames() const {
  return inputNames_;
}

const std::vector<std::string>& MathExpressionParser::outputNames() const {
  return outputNames_;
}
} // namespace diamond::js
