# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

import os
import sys

def echo_env_var(name):
    value = os.getenv(name, "-")
    print(f"{name}: {value}")
}


def main():
    try:
        command = sys.argv[2]
    except IndexError:
        print("error: not enough arguments, the command for the app under test needs to be specifed")
        sys.exit(1)

    if command == "non-existing":
      echo_env_var('DOES_NOT_EXIST');
    elif command == "existing":
      echo_env_var('TEST_VAR');
    elif command == "node-options":
      echo_env_var('NODE_OPTIONS');
    elif command == 'node-options-twice':
      echo_env_var('NODE_OPTIONS');
      process.stdout.write('; ');
      echo_env_var('NODE_OPTIONS');
    elif command == 'otel-resource-attributes':
      echo_env_var('OTEL_RESOURCE_ATTRIBUTES');
    elif command == 'java-tool-options':
      echo_env_var('JAVA_TOOL_OPTIONS');
    elif command == 'dotnet-startup-hooks':
      echo_env_var('DOTNET_STARTUP_HOOKS');
    else:
      print(f"unknown test app command: {command}");
      sys.exit(1);

if __name__ == "__main__":
    main()
