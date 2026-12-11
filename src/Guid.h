#pragma once

#include <guiddef.h>

// {8B7C4E12-9F3A-4D65-A82C-19E4B07D3F21}
inline constexpr GUID CLSID_CRMThumbnailProvider = {
    0x8b7c4e12, 0x9f3a, 0x4d65, {0xa8, 0x2c, 0x19, 0xe4, 0xb0, 0x7d, 0x3f, 0x21}};

// {A2C4E891-5D73-4F02-9B14-6E8A0D3C7519}
inline constexpr GUID CLSID_CRMPropertyHandler = {
    0xa2c4e891, 0x5d73, 0x4f02, {0x9b, 0x14, 0x6e, 0x8a, 0x0d, 0x3c, 0x75, 0x19}};

inline constexpr wchar_t kClsidCRMThumbnailProviderStr[] = L"{8B7C4E12-9F3A-4D65-A82C-19E4B07D3F21}";
inline constexpr wchar_t kClsidCRMPropertyHandlerStr[] = L"{A2C4E891-5D73-4F02-9B14-6E8A0D3C7519}";
inline constexpr wchar_t kThumbnailProviderShellExGuidStr[] = L"{E357FCCD-A995-4576-B01F-234630154E96}";
