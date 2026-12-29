#ifndef MTOP_BENCHMARK_DATA_H
#define MTOP_BENCHMARK_DATA_H

#include <mex.h>
#include <cstdio>
#include <string>

// Resolve data next to this MEX once per load, independently on each worker.
// All suite-relative filenames are ASCII. The installation path need not be.
#ifdef _WIN32
using BenchmarkPath = std::wstring;
#else
using BenchmarkPath = std::string;
#endif

static BenchmarkPath benchmarkDirectory()
{
    mxArray *name = mxCreateString(mexFunctionName());
    mxArray *file = nullptr;
    int status = mexCallMATLAB(1, &file, 1, &name, "which");
    mxDestroyArray(name);
    if (status || !file || mxIsEmpty(file))
        mexErrMsgIdAndTxt("MToP:MexPath", "Cannot locate %s.", mexFunctionName());
#ifdef _WIN32
    const mxChar *chars = mxGetChars(file);
    BenchmarkPath path(chars, chars + mxGetNumberOfElements(file));
    const auto separator = path.find_last_of(L"/\\");
#else
    char *chars = mxArrayToUTF8String(file);
    BenchmarkPath path(chars);
    mxFree(chars);
    const auto separator = path.find_last_of('/');
#endif
    mxDestroyArray(file);
    if (separator == BenchmarkPath::npos)
        mexErrMsgIdAndTxt("MToP:MexPath", "Expected an absolute path for %s.", mexFunctionName());
    return path.substr(0, separator + 1);
}

static FILE *openBenchmarkData(const char *relative)
{
    static const BenchmarkPath folder = benchmarkDirectory();
#ifdef _WIN32
    const std::string name(relative);
    FILE *file = _wfopen((folder + BenchmarkPath(name.begin(), name.end())).c_str(), L"r");
#else
    FILE *file = fopen((folder + relative).c_str(), "r");
#endif
    if (!file)
        mexErrMsgIdAndTxt("MToP:BenchmarkData", "Cannot read %s next to %s.", relative, mexFunctionName());
    return file;
}

#endif
