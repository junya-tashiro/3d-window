# 3D Window

A macOS prototype for a pseudo-3D window effect using face tracking and dynamic camera control.

This project experiments with changing the rendered camera viewpoint based on the user’s face position detected by the device camera, creating a depth-aware window-like visual effect.


## Overview

- Uses face detection to estimate the viewer’s position
- Updates both camera position and projection parameters dynamically
- Implements an off-axis projection to achieve a pseudo-3D parallax effect

This repository focuses on **interaction logic and rendering control**, rather than high-quality 3D assets.


## Environment

- Xcode: latest stable version recommended
- Language: Swift
- Frameworks:
  - AVFoundation
  - Vision
  - SceneKit / SwiftUI (depending on build target)


## Project Structure

```
.
├── 3d_window/                # Application source code
├── 3d_windowTests/           # Unit tests
├── 3d_windowUITests/         # UI tests
├── 3d_window.xcodeproj       # Xcode project
└── .gitignore
```


## Assets

Local assets such as images and 3D models (`.png`, `.jpg`, `.dae`, `.scn`) are intentionally **not tracked** in this repository.

If you want to run the project with your own assets:
- Place them under `3d_window/`
- Update the corresponding SceneKit or rendering code as needed


## Build & Run

1. Open `3d_window.xcodeproj` with Xcode
2. Select a valid build target
3. Build and run the project

Camera access permission is required for face tracking.


## Technical Article (Japanese)

A detailed technical explanation of this project is available [here](https://note.com/j_t0310/n/n6242a2345207).

## License

This project is released under the MIT License.  
See the `LICENSE` file for details.