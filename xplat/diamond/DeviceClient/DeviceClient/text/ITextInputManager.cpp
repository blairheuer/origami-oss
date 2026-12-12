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

#include "ITextInputManager.h"
#include <diamond/utils/xlog.h>

#define LOG_TAG "ITextInputManager"
#define ENABLE_DLOG 0

namespace diamond::client::text {

std::optional<diamond::engine::RendererTextInput>
ITextInputManager::textInput() {
  if (textInputNeedToBeSent_) {
    DLOGD("sent input");
    return textInput_;
  } else {
    return std::nullopt;
  }
}

void ITextInputManager::textInputDidUpdate(const std::string& text) {
  textInput_.layerPath = editingTextLayerPath_;
  textInput_.text = std::move(text);
  onTextInputDidChange_();
}

void ITextInputManager::handleTextInputStatus(
    const diamond::engine::RendererTextInputStatus& textInputStatus,
    std::function<bool(void)> hasTextInputRendered) {
  const diamond::engine::PatchIndexPath& editingTextLayerPath =
      textInputStatus.editingTextLayerPath;

  if (editingTextLayerPath_ != editingTextLayerPath) {
    // If we already had a text layer editing but the new editing layer is empty
    // we just end it. when both editing layers aren't empty means we're just
    // switching to a different input. finally the last case is just start the
    // text editing.
    if (!editingTextLayerPath_.empty() && editingTextLayerPath.empty()) {
      // Ended text editing
      endedTextEditing(editingTextLayerPath_);
    } else if (
        !editingTextLayerPath_.empty() && !editingTextLayerPath.empty()) {
      setInitialText_(
          textInputStatus.editingTextLayerPath, textInputStatus.currentText);
      // Switch text editing
      switchTextEditingInput(
          editingTextLayerPath_,
          editingTextLayerPath,
          textInputStatus.currentText,
          false,
          textInputStatus.keyboard,
          textInputStatus.theme,
          textInputStatus.spellcheck);

    } else {
      setInitialText_(
          textInputStatus.editingTextLayerPath, textInputStatus.currentText);
      beganTextEditing(
          editingTextLayerPath,
          textInputStatus.currentText,
          false,
          textInputStatus.keyboard,
          textInputStatus.theme,
          textInputStatus.spellcheck);
    }
  } else if (!editingTextLayerPath.empty()) {
    // Updating editing text
    updateEditingText(
        editingTextLayerPath,
        textInputStatus.currentText,
        hasTextInputRendered);
  }

  editingTextLayerPath_ = editingTextLayerPath;
}

void ITextInputManager::setInitialText_(
    const diamond::engine::PatchIndexPath& editingTextLayerPath,
    const std::string& text) {
  textInput_.layerPath = editingTextLayerPath;
  textInput_.text = text;
}

diamond::engine::FrameNumber ITextInputManager::textFieldLastChangedFrame() {
  return textFieldLastChangedFrame_;
}

void ITextInputManager::onTextInputDidChange_() {
  auto nextFrame = currentRendererFrame_ + 1;
  textInputNeedToBeSent_ = true;
  textInput_.lastChangedFrame = nextFrame;
  textFieldLastChangedFrame_ = nextFrame;
}

void ITextInputManager::onPressActionKey() {
  DLOGD("OnPressActionKey");
  textInput_.layerPath = editingTextLayerPath_;
  textInput_.enterPressed = true;
  onTextInputDidChange_();
}

void ITextInputManager::setKeyboardHeight(
    diamond::engine::Float height,
    diamond::engine::Float progress,
    bool fakeKeyboardTapped) {
  textInput_.layerPath = editingTextLayerPath_;
  textInput_.keyboardHeight = height;
  textInput_.keyboardProgress = progress;
  textInput_.fakeKeyboardTapped = fakeKeyboardTapped;
  onTextInputDidChange_();
}

void ITextInputManager::textInputWasSent() {
  textInputNeedToBeSent_ = false;
  textInput_.clearTransient();
}

void ITextInputManager::rendererDidUpdateFrameNumber(
    diamond::engine::FrameNumber frameNumber) {
  currentRendererFrame_ = frameNumber;
}
} // namespace diamond::client::text
