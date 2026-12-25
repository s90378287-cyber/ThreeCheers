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
    // 화면 글자 원문은 한국어. 번역은 Resources/Localizable.xcstrings (ko · en), 앱 이름·권한 문구는 InfoPlist.xcstrings
    defaultLocalization: "ko",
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
            appIcon: .asset("AppIcon"),
            accentColor: .presetColor(.purple),
            supportedDeviceFamilies: [
                .pad,
                .phone
            ],
            supportedInterfaceOrientations: [
                .portrait
            ],
            capabilities: [
                // 음성 기록: 말하면 실시간으로 글자로 받아쓴다 (녹음 파일은 남기지 않음)
                .microphone(purposeString: "말로 뿌듯을 기록하려면 마이크 권한이 필요해요. 녹음 소리는 저장하지 않아요."),
                .speechRecognition(purposeString: "말한 내용을 글자로 받아쓰려면 음성 인식 권한이 필요해요."),
                // 꽃다발·올해의 뿌듯 카드를 사진 앱에 저장
                .photoLibraryAdd(purposeString: "뿌듯 카드를 사진 앱에 저장하려면 사진 추가 권한이 필요해요.")
            ]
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
