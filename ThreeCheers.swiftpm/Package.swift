// swift-tools-version: 5.9

// 뿌듯 (ThreeCheers) — Swift Playgrounds 앱 패키지
//
// - iPad: 파일 앱에서 ThreeCheers.swiftpm 을 Swift Playgrounds 로 연다.
// - Mac: 같은 폴더를 Xcode 로 연다.
// - Swift Playgrounds 의 "앱 설정"에서 이름·아이콘·권한을 바꾸면 이 파일이 자동으로 다시 쓰인다.
//   그 경우 바뀐 Package.swift 를 그대로 GitHub 에 올리면 된다.
//
// TODO(배포 전): bundleIdentifier 를 본인 Apple 개발자 계정에 맞게 바꾸고 teamIdentifier 를 추가한다.

import PackageDescription
import AppleProductTypes

let package = Package(
    name: "ThreeCheers",
    platforms: [
        .iOS("17.0")
    ],
    products: [
        .iOSApplication(
            name: "뿌듯",
            targets: ["AppModule"],
            bundleIdentifier: "com.threecheers.app",
            displayVersion: "0.1.0",
            bundleVersion: "1",
            appIcon: .placeholder(icon: .heart),
            accentColor: .presetColor(.purple),
            supportedDeviceFamilies: [
                .pad,
                .phone
            ],
            supportedInterfaceOrientations: [
                .portrait
            ],
            capabilities: [
                // 꽃다발·올해의 뿌듯 카드를 사진 앱에 저장
                .photoLibraryAdd(purposeString: "뿌듯 카드를 사진 앱에 저장하려면 사진 추가 권한이 필요해요.")
            ]
            // 음성 기록을 구현할 때 Swift Playgrounds 의 앱 설정 > 기능(Capabilities)에서
            // 마이크·음성 인식 권한을 추가한다. (손으로 쓰지 말고 앱 설정 화면을 쓰면 정확한 형식으로 들어간다)
        )
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            path: ".",
            // 제목용 둥근 고딕(나눔스퀘어라운드). OFL 라이선스: docs/fonts/NanumSquareRound-OFL.txt
            resources: [
                .process("Resources")
            ]
        )
    ]
)
