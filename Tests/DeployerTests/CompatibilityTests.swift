import Foundation
import Mist
import Testing
import Vapor
@testable import deployer

struct CompatibilityTests {
    @Test
    func multipartFormRoundTrip() throws {
        struct Form: Codable, Equatable {
            let name: String
            let mode: String
        }
        let form = Form(name: "Fixture", mode: "manual")
        let config = ContentConfiguration.default()
        var body = ByteBuffer()
        var headers = HTTPHeaders()
        try config.requireEncoder(for: .formData).encode(form, to: &body, headers: &headers)
        let decoded = try config.requireDecoder(for: .formData).decode(Form.self, from: body, headers: headers)
        #expect(decoded == form)
    }

    @Test
    func mistAssetsUseReviewedSHA256Digests() {
        #expect(MistAsset.mist.etag == "\"bf576f0ed693063cacc095c69a2c81b8f00d8d5471bbff7c7f20f51d7291bae0\"")
        #expect(MistAsset.morphdom.etag == "\"ca0d5a1d084492266c5917226fc8f70d34ef0d62afadbe3fc8b0a133376ee88b\"")
    }

    @Test(arguments: ["--help", "list", "deploy", "run", "version"])
    func singleCommandsDoNotBootServer(_ command: String) {
        let env = Environment(name: "testing", arguments: ["deployer", command])
        #expect(!Deployer.shouldConfigureServer(for: env))
    }

    @Test
    func explicitServeAndHelpAreDistinct() {
        let args = ["deployer", "serve", "--hostname", "127.0.0.1"]
        #expect(Deployer.shouldConfigureServer(for: Environment(name: "testing", arguments: args)))
        #expect(!Deployer.shouldConfigureServer(for: Environment(name: "testing", arguments: args + ["--help"])))
    }

    @Test
    func manualConfigurationRoundTrip() throws {
        let base = URL(fileURLWithPath: "/tmp/fixture/ops", isDirectory: true)
        let target = TargetConfiguration(
            name: "Fixture", directory: "../checkout", buildMode: "release",
            pusheventPath: "/pushevent/Fixture", deploymentMode: .manual,
            binaryBehaviour: .newest(count: 5), appPort: 9080, branch: "main",
            testing: true, healthCheckPath: "/ready"
        )
        let config = Configuration(
            port: 9081, dbFile: "deployer.db", deployerDirectory: ".",
            socketPath: "/deployer/ws", panelRoute: "/deployer", serviceHome: "/tmp/fixture",
            swiftPath: "/usr/bin", target: target, serviceBackend: .systemd,
            buildFromSource: false, deployerBranch: "main"
        )
        let data = try JSONEncoder().encode(config)
        var decoded = try JSONDecoder().decode(Configuration.self, from: data).resolved(relativeTo: base)
        #expect(decoded.target.deploymentMode == .manual)
        #expect(decoded.target.testing)
        #expect(decoded.target.healthCheckPath == "/ready")
        #expect(decoded.target.directory == "/tmp/fixture/checkout")
        #expect(decoded.dbFile == "/tmp/fixture/ops/deployer.db")
        #expect(decoded.serviceBackend == .systemd)
        decoded.target.appPort = 0
        #expect(throws: Configuration.Error.self) { try decoded.resolved(relativeTo: base) }
    }
}
