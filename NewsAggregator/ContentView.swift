//
//  ContentView.swift
//  NewsAggregator
//
//  Created by Nagaraj G on 19/03/26.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            NewsFeedView()
        } else {
            // Fallback for iOS 17 - show without translation
            NewsFeedViewLegacy()
        }
    }
}

// MARK: - Legacy View (iOS 17, no translation)
/// News feed view for iOS versions that don't support programmatic translation
struct NewsFeedViewLegacy: View {
    @StateObject private var viewModel = NewsFeedViewModel()
    @State private var selectedArticle: Article?

    private let backgroundColor = Color(red: 0.96, green: 0.96, blue: 0.94)

    var body: some View {
        NavigationStack {
            ZStack {
                backgroundColor.ignoresSafeArea()

                if viewModel.isLoading && viewModel.articles.isEmpty {
                    VStack(spacing: 16) {
                        ProgressView()
                            .tint(.black)
                        Text("Fetching the latest news...")
                            .font(.custom("Georgia", size: 16))
                            .italic()
                            .foregroundStyle(.black.opacity(0.6))
                    }
                } else if viewModel.articles.isEmpty && viewModel.hasErrors {
                    VStack(spacing: 20) {
                        Image(systemName: "newspaper")
                            .font(.system(size: 60))
                            .foregroundStyle(.black.opacity(0.3))

                        Text("Unable to Load News")
                            .font(.custom("Georgia", size: 24))
                            .fontWeight(.bold)

                        Button("Try Again") {
                            Task {
                                await viewModel.loadFeeds()
                            }
                        }
                        .font(.custom("Georgia", size: 16))
                    }
                } else {
                    List(viewModel.articles) { article in
                        ArticleRowView(article: article)
                            .listRowBackground(backgroundColor)
                            .listRowSeparator(.hidden)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedArticle = article
                            }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .background(backgroundColor)
                    .refreshable {
                        await viewModel.loadFeeds()
                    }
                }
            }
            .navigationTitle("The Daily Wire")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(backgroundColor, for: .navigationBar)
            .sheet(item: $selectedArticle) { article in
                ArticleDetailView(article: article)
            }
        }
        .task {
            // No translation service for legacy - just load feeds
            await viewModel.loadFeeds()
        }
    }
}
