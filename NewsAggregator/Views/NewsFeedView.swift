//
//  NewsFeedView.swift
//  NewsAggregator
//

import SwiftUI
import Translation

@available(iOS 18.0, macOS 15.0, *)
struct NewsFeedView: View {
    @StateObject private var viewModel = NewsFeedViewModel()
    @State private var selectedArticle: Article?

    // Translation service - shared instance
    @ObservedObject private var translationService = TranslationService.shared

    // 1940s newspaper colors
    private let backgroundColor = Color(red: 0.96, green: 0.96, blue: 0.94) // Off-white/cream
    private let textColor = Color.black

    var body: some View {
        NavigationStack {
            ZStack {
                backgroundColor.ignoresSafeArea()

                if (viewModel.isLoading || viewModel.isTranslating) && viewModel.articles.isEmpty {
                    loadingView
                } else if viewModel.articles.isEmpty && viewModel.hasErrors {
                    errorView
                } else {
                    articleList
                }
            }
            .navigationTitle("The Daily Wire")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(backgroundColor, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if viewModel.hasErrors {
                        Button {
                            viewModel.showingErrors = true
                        } label: {
                            Image(systemName: "exclamationmark.triangle")
                                .foregroundStyle(.black.opacity(0.6))
                        }
                    }
                }
            }
            .alert("Feed Errors", isPresented: $viewModel.showingErrors) {
                Button("Dismiss", role: .cancel) { }
            } message: {
                Text(viewModel.errorDetails)
            }
            .sheet(item: $selectedArticle) { article in
                ArticleDetailView(article: article)
            }
        }
        // Attach translation handler for Apple Translation
        .translationHandler(provider: translationService.appleProvider)
        .task {
            // Configure ViewModel with translation service
            viewModel.configure(translationService: translationService)
            await viewModel.loadFeeds()
        }
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .tint(.black)
            Text(viewModel.isTranslating ? "Translating articles..." : "Fetching the latest news...")
                .font(.custom("Georgia", size: 16))
                .italic()
                .foregroundStyle(.black.opacity(0.6))
        }
    }

    private var errorView: some View {
        VStack(spacing: 20) {
            Image(systemName: "newspaper")
                .font(.system(size: 60))
                .foregroundStyle(.black.opacity(0.3))

            Text("Unable to Load News")
                .font(.custom("Georgia", size: 24))
                .fontWeight(.bold)

            Text(viewModel.errorDetails)
                .font(.custom("Georgia", size: 14))
                .foregroundStyle(.black.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Button("Try Again") {
                Task {
                    await viewModel.loadFeeds()
                }
            }
            .font(.custom("Georgia", size: 16))
            .foregroundStyle(.black)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .overlay(
                Rectangle()
                    .stroke(.black, lineWidth: 1)
            )
        }
    }

    private var articleList: some View {
        List {
            // Masthead section
            Section {
                mastheadView
                    .listRowBackground(backgroundColor)
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
            }

            // Error banner if some feeds failed
            if viewModel.hasErrors && !viewModel.articles.isEmpty {
                Section {
                    errorBanner
                        .listRowBackground(backgroundColor)
                        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 8, trailing: 16))
                        .listRowSeparator(.hidden)
                }
            }

            // Translation error banner
            if viewModel.hasTranslationErrors {
                Section {
                    translationErrorBanner
                        .listRowBackground(backgroundColor)
                        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 8, trailing: 16))
                        .listRowSeparator(.hidden)
                }
            }

            // Articles
            Section {
                ForEach(viewModel.articles) { article in
                    ArticleRowView(article: article)
                        .listRowBackground(backgroundColor)
                        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                        .listRowSeparator(.hidden)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedArticle = article
                        }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(backgroundColor)
        .refreshable {
            await viewModel.loadFeeds()
        }
    }

    private var mastheadView: some View {
        VStack(spacing: 4) {
            // Date line
            Text(formattedDate)
                .font(.custom("Georgia", size: 12))
                .tracking(2)
                .foregroundStyle(.black.opacity(0.6))

            // Thin rule
            Rectangle()
                .fill(.black)
                .frame(height: 1)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)

            // Edition info
            Text("AGGREGATED FROM \(NewsSource.allSources.count) SOURCES")
                .font(.custom("Georgia", size: 10))
                .tracking(3)
                .foregroundStyle(.black.opacity(0.5))
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
    }

    private var errorBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 12))

            Text(viewModel.errorSummary)
                .font(.custom("Georgia", size: 12))
                .italic()

            Spacer()

            Button("Details") {
                viewModel.showingErrors = true
            }
            .font(.custom("Georgia", size: 12))
            .foregroundStyle(.black)
        }
        .foregroundStyle(.black.opacity(0.6))
        .padding(12)
        .background(Color.black.opacity(0.05))
    }

    private var translationErrorBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "character.bubble")
                .font(.system(size: 12))

            Text("Some articles could not be translated")
                .font(.custom("Georgia", size: 12))
                .italic()

            Spacer()
        }
        .foregroundStyle(.black.opacity(0.6))
        .padding(12)
        .background(Color.orange.opacity(0.1))
    }

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d, yyyy"
        return formatter.string(from: Date()).uppercased()
    }
}

@available(iOS 18.0, macOS 15.0, *)
#Preview {
    NewsFeedView()
}
