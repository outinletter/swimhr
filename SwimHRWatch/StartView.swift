import SwiftUI

struct StartView: View {
    @EnvironmentObject var workout: WorkoutManager

    var body: some View {
        List {
            Picker("Pool", selection: $workout.poolLength) {
                Text("25 m").tag(25.0)
                Text("50 m").tag(50.0)
                Text("25 yd").tag(22.86)
            }
            .disabled(workout.isOpenWater)
            Toggle("Open water", isOn: $workout.isOpenWater)
            Button {
                workout.start()
            } label: {
                Label("Start", systemImage: "figure.pool.swim")
                    .frame(maxWidth: .infinity)
            }
            .tint(.pCyan)
            .buttonStyle(.borderedProminent)
        }
        .navigationTitle("SwimHR")
        .navigationDestination(isPresented: $workout.isActive) {
            SessionView().navigationBarBackButtonHidden()
        }
        .task { await workout.requestAuthorization() }
    }
}
