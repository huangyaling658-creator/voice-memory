import SwiftUI

struct HomeView: View {
    @Bindable var viewModel: VoiceMemoryViewModel

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(.systemBackground), Color(red: 0.95, green: 0.93, blue: 1.0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    headerSection
                    Spacer()
                    contentSection
                    Spacer()
                    recordingSection
                }
                .padding(.bottom, 20)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.generateDailySummary()
                    } label: {
                        HStack(spacing: 4) {
                            if viewModel.isGeneratingSummary {
                                ProgressView()
                                    .scaleEffect(0.7)
                            }
                            Image(systemName: "doc.text.magnifyingglass")
                            Text("今日总结")
                                .font(.caption)
                        }
                    }
                    .disabled(viewModel.isGeneratingSummary)
                }
            }
            .sheet(isPresented: $viewModel.showDailySummary) {
                DailySummaryView(summary: viewModel.dailySummary ?? "")
            }
        }
        .onAppear {
            viewModel.requestMicrophonePermission()
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 8) {
            Text("Voice Memory")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(red: 0.4, green: 0.3, blue: 0.9), Color(red: 0.6, green: 0.4, blue: 1.0)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            Text("用声音记录思考，用AI整理记忆")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 20)
    }

    // MARK: - Content

    @ViewBuilder
    private var contentSection: some View {
        if viewModel.isRecording {
            recordingAnimationView
        } else if viewModel.isProcessing {
            processingView
        } else if let memory = viewModel.latestMemory {
            latestResultView(memory)
        } else {
            emptyStateView
        }
    }

    private var recordingAnimationView: some View {
        VStack(spacing: 24) {
            WaveformView(level: viewModel.recorder.currentLevel)
                .frame(height: 120)
                .padding(.horizontal, 30)

            Text("正在录制...")
                .font(.headline)
                .foregroundStyle(Color(red: 0.4, green: 0.3, blue: 0.9))

            Text("点击下方按钮结束录音")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.95)))
    }

    private var processingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
                .tint(Color(red: 0.4, green: 0.3, blue: 0.9))

            Text(viewModel.processingStage.rawValue)
                .font(.headline)
                .foregroundStyle(.secondary)
                .animation(.easeInOut, value: viewModel.processingStage.rawValue)
        }
        .transition(.opacity)
    }

    private func latestResultView(_ memory: VoiceMemory) -> some View {
        ScrollView {
            MemoryCardView(memory: memory, viewModel: viewModel, isExpanded: true)
                .padding(.horizontal)
        }
        .transition(.opacity.combined(with: .move(edge: .bottom)))
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "waveform.circle")
                .font(.system(size: 80))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(red: 0.4, green: 0.3, blue: 0.9).opacity(0.3),
                                 Color(red: 0.6, green: 0.4, blue: 1.0).opacity(0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Text("点击下方按钮开始录音")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - Recording Button

    private var recordingSection: some View {
        VStack(spacing: 12) {
            Button {
                withAnimation(.spring(duration: 0.3)) {
                    viewModel.toggleRecording()
                }
            } label: {
                ZStack {
                    if viewModel.isRecording {
                        Circle()
                            .fill(Color.red.opacity(0.15))
                            .frame(width: 100, height: 100)
                            .scaleEffect(viewModel.isRecording ? 1.3 : 1.0)
                            .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: viewModel.isRecording)

                        Circle()
                            .fill(Color.red.opacity(0.3))
                            .frame(width: 80, height: 80)

                        RoundedRectangle(cornerRadius: 8)
                            .fill(.white)
                            .frame(width: 24, height: 24)
                    } else {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 0.4, green: 0.3, blue: 0.9), Color(red: 0.6, green: 0.4, blue: 1.0)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 80, height: 80)
                            .shadow(color: Color(red: 0.4, green: 0.3, blue: 0.9).opacity(0.4), radius: 15, y: 5)

                        Image(systemName: "mic.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(.white)
                    }
                }
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isProcessing)

            Text(viewModel.isRecording ? "点击结束" : "点击录音")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
