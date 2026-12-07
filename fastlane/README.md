fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

### all_metadata

```sh
[bundle exec] fastlane all_metadata
```



----


## Mac

### mac metadata

```sh
[bundle exec] fastlane mac metadata
```

Push metadata to the Mac App Store

### mac release

```sh
[bundle exec] fastlane mac release
```

Push a new release build to the Mac App Store

----


## iOS

### ios app_event

```sh
[bundle exec] fastlane ios app_event
```

Create or update an In-App Event as a draft: fastlane ios app_event dir:lny2027 [apply:true] [submit:true]

Without apply it is a read-only dry run. Folder: fastlane/creative_assets/events/<dir>

### ios tests

```sh
[bundle exec] fastlane ios tests
```

Test on the newest available iPhone and iPad simulators

### ios screenshots

```sh
[bundle exec] fastlane ios screenshots
```



### ios metadata

```sh
[bundle exec] fastlane ios metadata
```

Push metadata only to the iOS App Store

### ios release

```sh
[bundle exec] fastlane ios release
```

Push a new release build to the App Store

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
