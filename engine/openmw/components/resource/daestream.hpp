// SPDX-License-Identifier: GPL-3.0-or-later
#ifndef LC_DAE_STREAM_HPP
#define LC_DAE_STREAM_HPP

#include <istream>
#include <iterator>
#include <sstream>
#include <stdexcept>
#include <string>

#include <osgDB/ReaderWriter>

namespace Resource
{
    // OSG 3.6.5's daeReader::convert(istream&) allocates exactly tellg()
    // bytes, then passes the buffer to COLLADA DOM openFromMemory without
    // adding a C-string terminator. Supply the terminator in the stream
    // itself. Keep the original XML file and its content hash unchanged.
    // See OpenSceneGraph-3.6.5/src/osgPlugins/dae/daeReader.cpp.
    inline osgDB::ReaderWriter::ReadResult readColladaStream(
        osgDB::ReaderWriter& reader, std::istream& input, const osgDB::Options* options)
    {
        input.clear();
        input.seekg(0, std::ios::beg);
        if (!input)
            throw std::runtime_error("Cannot rewind COLLADA stream");

        std::string xml((std::istreambuf_iterator<char>(input)), std::istreambuf_iterator<char>());
        if (xml.empty() || input.bad())
            throw std::runtime_error("Cannot read COLLADA stream");

        // Generated and imported COLLADA XML remain ordinary text on disk.
        // The temporary stream alone includes the required final zero byte.
        if (xml.back() != '\0')
            xml.push_back('\0');
        std::istringstream padded(xml, std::ios::in | std::ios::binary);
        return reader.readNode(padded, options);
    }
}
#endif
