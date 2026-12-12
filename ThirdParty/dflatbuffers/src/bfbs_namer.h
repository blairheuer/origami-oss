// Modified by Meta Platforms, Inc. and affiliates for Origami Studio from
// google/flatbuffers 06c5c7ed (2.0.8): the namespace and include directory are
// renamed to dflatbuffers.

#ifndef FLATBUFFERS_BFBS_NAMER
#define FLATBUFFERS_BFBS_NAMER

#include "dflatbuffers/reflection.h"
#include "namer.h"

namespace dflatbuffers {

// Provides Namer capabilities to types defined in the dflatbuffers reflection.
class BfbsNamer : public Namer {
 public:
  explicit BfbsNamer(Config config, std::set<std::string> keywords)
      : Namer(config, std::move(keywords)) {}

  using Namer::Constant;
  using Namer::Denamespace;
  using Namer::Directories;
  using Namer::Field;
  using Namer::File;
  using Namer::Function;
  using Namer::Method;
  using Namer::Namespace;
  using Namer::NamespacedType;
  using Namer::ObjectType;
  using Namer::Type;
  using Namer::Variable;
  using Namer::Variant;

  template<typename T>
  std::string Denamespace(T t, std::string &namespace_prefix,
                          const char delimiter = '.') const {
    return Namer::Denamespace(t->name()->c_str(), namespace_prefix, delimiter);
  }

  template<typename T>
  std::string Denamespace(T t, const char delimiter = '.') const {
    return Namer::Denamespace(t->name()->c_str(), delimiter);
  }
};

}  // namespace dflatbuffers

#endif  // FLATBUFFERS_BFBS_NAMER