import SwiftUI

/// Uygulamaya gömülü Octopus marka işareti.
public struct DefaultBrandLogoView: View {

    public init() {}

    public var body: some View {
        Image("OctopusDefaultLogo")
            .resizable()
            .scaledToFit()
    }
}
