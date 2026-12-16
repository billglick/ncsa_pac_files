// ESLint configuration for PAC (Proxy Auto-Config) files.
//
// PAC files are plain ES5 scripts evaluated by a browser/proxy JS engine:
// no modules, no modern syntax. The PAC helper functions are provided by
// the engine at runtime, so they are declared as globals here.
import js from "@eslint/js";

export default [
  {
    // Matches node_modules at any depth (the npm install lives in ci/).
    ignores: ["**/node_modules/**"],
  },
  {
    files: ["**/*.pac"],
    languageOptions: {
      ecmaVersion: 5,
      sourceType: "script",
      globals: {
        // PAC helper functions from the original Netscape specification
        dnsDomainIs: "readonly",
        dnsDomainLevels: "readonly",
        dnsResolve: "readonly",
        isInNet: "readonly",
        isPlainHostName: "readonly",
        isResolvable: "readonly",
        localHostOrDomainIs: "readonly",
        myIpAddress: "readonly",
        shExpMatch: "readonly",
        // Date/time helpers
        dateRange: "readonly",
        timeRange: "readonly",
        weekdayRange: "readonly",
        // IPv6 / Microsoft PAC extensions
        dnsResolveEx: "readonly",
        getClientVersion: "readonly",
        isInNetEx: "readonly",
        isResolvableEx: "readonly",
        myIpAddressEx: "readonly",
        sortIpAddressList: "readonly",
        // Debugging hook provided by some PAC engines
        alert: "readonly",
      },
    },
    rules: {
      ...js.configs.recommended.rules,

      // Reusing `var i` as the loop counter across subnet lists is valid
      // ES5 and idiomatic in PAC files, so do not flag it.
      "no-redeclare": "off",

      // The engine invokes the PAC entry point; it is never called from
      // within the file, and the url/host arguments are often unused.
      "no-unused-vars": [
        "error",
        {
          args: "none",
          varsIgnorePattern: "^FindProxyForURL(Ex)?$",
        },
      ],

      // Style
      "indent": ["error", 4],
      "semi": "error",
      "quotes": ["error", "double"],
      "no-trailing-spaces": "error",
      "eol-last": "error",
      "no-multiple-empty-lines": ["error", { max: 2 }],
    },
  },
];
