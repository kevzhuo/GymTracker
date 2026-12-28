#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
xcrun swiftc -target "$(uname -m)-apple-macosx14.0" \
  GymTracker/Models/*.swift GymTracker/Persistence/WorkoutFactory.swift \
  GymTracker/Utilities/Date+Calendar.swift Tests/WorkoutRegression.swift \
  -o .build/WorkoutRegression
.build/WorkoutRegression
xcodebuild -project GymTracker.xcodeproj -scheme GymTracker \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
