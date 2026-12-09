#include <algorithm>
#include <cstdint>
#include <iostream>
#include <string>

#include "absl/time/time.h"
#include "ipc/ipc.h"
#include "protocol/candidate_window.pb.h"
#include "protocol/commands.pb.h"

namespace {

using mozc::commands::Input;
using mozc::commands::KeyEvent;
using mozc::commands::Output;

bool Call(const Input& input, Output& output) {
  mozc::IPCClient client("session");
  std::string request;
  std::string response;
  if (!input.SerializeToString(&request) ||
      !client.Call(request, &response, absl::Seconds(10)) ||
      !output.ParseFromString(response) ||
      output.error_code() != Output::SESSION_SUCCESS) {
    std::cerr << "Mozc IPC command failed: " << input.type() << '\n';
    return false;
  }
  return true;
}

bool Convert(std::uint64_t session_id) {
  Input input;
  input.set_type(Input::SEND_KEY);
  input.set_id(session_id);

  KeyEvent* key = input.mutable_key();
  key->set_mode(mozc::commands::HIRAGANA);
  key->set_activated(true);
  key->set_key_string("かんじ");

  Output output;
  if (!Call(input, output) || !output.consumed()) {
    std::cerr << "Mozc did not consume the kana input\n";
    return false;
  }

  key->Clear();
  key->set_special_key(KeyEvent::SPACE);
  if (!Call(input, output) || !output.consumed()) {
    std::cerr << "Mozc did not consume the conversion key\n";
    return false;
  }

  const auto& candidates = output.all_candidate_words().candidates();
  const bool found =
      std::any_of(candidates.begin(), candidates.end(),
                  [](const auto& word) { return word.value() == "漢字"; });
  if (!found) {
    std::cerr << "Expected the conversion candidate 漢字 for かんじ\n";
  }
  return found;
}

}  // namespace

int main() {
  Input input;
  input.set_type(Input::CREATE_SESSION);
  Output output;
  if (!Call(input, output) || output.id() == 0) {
    std::cerr << "Mozc did not create a session\n";
    return 1;
  }

  const std::uint64_t session_id = output.id();
  const bool converted = Convert(session_id);
  input.set_type(Input::DELETE_SESSION);
  input.set_id(session_id);
  const bool deleted = Call(input, output);
  if (!converted || !deleted) {
    return 1;
  }
  std::cout << "Mozc IPC conversion passed: かんじ → 漢字\n";
}
