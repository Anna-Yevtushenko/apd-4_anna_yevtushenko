import UIKit

@MainActor
final class CatinderViewController: UIViewController {
    private enum Screen { case discovery, favorites }
    private let service: CatService
    private let store = FavoritesStore()
    private var selectedBreed: String?
    private var currentCat: Cat?
    private var loading = false
    private let discovery = UIStackView()
    private let favorites = UIStackView()
    private let spinner = UIActivityIndicatorView(style: .large)
    private let imageView = UIImageView()
    private let name = UILabel()
    private let breed = UILabel()
    private let error = UILabel()
    private let retry = UIButton(type: .system)
    private let nextButton = UIButton(type: .system)
    private let favorite = UIButton(type: .system)
    private let favoritesNavigationButton = UIButton(type: .system)
    private let empty = UILabel()
    private let favoriteRows = UIStackView()
    private let filterButton = UIButton(type: .system)
    private let filterMenu = UIStackView()
    private let filterPopover = UIView()
    private let discoverNavigationButton = UIButton(type: .system)
    private let catCard = UIView()
    private let catCardContent = UIStackView()
    private let backgroundImageView = UIImageView()

    init() {
        if ProcessInfo.processInfo.environment["CATINDER_RESET"] == "1" {
            FavoritesStore.reset()
            UserDefaults.standard.removeObject(forKey: "catinder.selectedBreed")
        }
        service = FixtureCatService(failFirst: ProcessInfo.processInfo.environment["CATINDER_SCENARIO"] == "fail-first")
        selectedBreed = UserDefaults.standard.string(forKey: "catinder.selectedBreed")
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        configureBackground()
        makeNavigation()
        makeDiscovery()
        makeFavorites()
        showDiscovery(load: true)
    }

    private func configureBackground() {
        backgroundImageView.image = UIImage(named: "discovery-background")
        backgroundImageView.contentMode = .scaleAspectFill
        backgroundImageView.alpha = 0.18
        backgroundImageView.translatesAutoresizingMaskIntoConstraints = false
        view.insertSubview(backgroundImageView, at: 0)
        NSLayoutConstraint.activate([
            backgroundImageView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backgroundImageView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            backgroundImageView.topAnchor.constraint(equalTo: view.topAnchor),
            backgroundImageView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func makeNavigation() {
        var discoverConfiguration = UIButton.Configuration.plain()
        discoverConfiguration.title = "All"
        discoverConfiguration.image = UIImage(systemName: "chevron.down")
        discoverConfiguration.imagePlacement = .trailing
        discoverConfiguration.imagePadding = 6
        discoverConfiguration.titleLineBreakMode = .byTruncatingTail
        discoverConfiguration.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 10)
        filterButton.configuration = discoverConfiguration
        filterButton.titleLabel?.numberOfLines = 1
        filterButton.titleLabel?.lineBreakMode = .byTruncatingTail
        filterButton.widthAnchor.constraint(equalToConstant: 126).isActive = true
        filterButton.heightAnchor.constraint(equalToConstant: 40).isActive = true
        filterButton.accessibilityIdentifier = "breed.selection"
        filterButton.addTarget(self, action: #selector(toggleFilterMenu), for: .touchUpInside)
        let filterItem = UIBarButtonItem(customView: filterButton)
        discoverNavigationButton.configuration = .plain()
        discoverNavigationButton.configuration?.title = "Discover"
        discoverNavigationButton.accessibilityIdentifier = "nav.discovery"
        discoverNavigationButton.addTarget(self, action: #selector(openDiscovery), for: .touchUpInside)
        var favoriteConfiguration = UIButton.Configuration.plain()
        favoriteConfiguration.title = "Favorites"
        favoriteConfiguration.image = UIImage(systemName: "heart")
        favoriteConfiguration.imagePadding = 6
        favoritesNavigationButton.configuration = favoriteConfiguration
        favoritesNavigationButton.accessibilityIdentifier = "nav.favorites"
        favoritesNavigationButton.addTarget(self, action: #selector(openFavorites), for: .touchUpInside)
        let saved = UIBarButtonItem(customView: favoritesNavigationButton)
        navigationItem.leftBarButtonItem = filterItem
        navigationItem.rightBarButtonItem = saved
    }

    private func makeDiscovery() {
        stack(discovery)
        configureFilterPopover()
        filterMenu.axis = .vertical; filterMenu.spacing = 4
        let all = button("All", id: "breed.all", action: #selector(allBreeds))
        let tabby = button("Tabby", id: "breed.tabby", action: #selector(tabby))
        let siamese = button("Siamese", id: "breed.siamese", action: #selector(siamese))
        [all, tabby, siamese].forEach { item in
            item.configuration = .gray()
            item.configuration?.cornerStyle = .capsule
            item.configuration?.title = item.accessibilityIdentifier?.replacingOccurrences(of: "breed.", with: "").capitalized
            filterMenu.addArrangedSubview(item)
        }
        spinner.accessibilityIdentifier = "cat.loading"; spinner.isAccessibilityElement = true; spinner.hidesWhenStopped = true
        discovery.addArrangedSubview(spinner)
        configureCatCard()
        imageView.contentMode = .scaleAspectFill; imageView.clipsToBounds = true; imageView.layer.cornerRadius = 18; imageView.tintColor = .systemOrange; imageView.heightAnchor.constraint(equalToConstant: 130).isActive = true
        imageView.accessibilityIdentifier = "cat.image"; imageView.isAccessibilityElement = true
        catCardContent.addArrangedSubview(imageView)
        name.font = .preferredFont(forTextStyle: .title2); name.textAlignment = .left; name.accessibilityIdentifier = "cat.name"; name.isAccessibilityElement = true
        breed.font = .preferredFont(forTextStyle: .body); breed.textColor = .secondaryLabel; breed.textAlignment = .left
        catCardContent.addArrangedSubview(name); catCardContent.addArrangedSubview(breed)
        discovery.addArrangedSubview(catCard)
        error.text = "Could not load a cat."; error.textColor = .systemRed; error.textAlignment = .center; error.accessibilityIdentifier = "cat.error"; error.isAccessibilityElement = true
        discovery.addArrangedSubview(error)
        retry.configuration = .filled(); retry.configuration?.title = "Retry"; retry.accessibilityIdentifier = "cat.retry"; retry.addTarget(self, action: #selector(loadCat), for: .touchUpInside)
        discovery.addArrangedSubview(retry)
        configure(nextButton, "Meet next cat", "cat.next", #selector(loadCat))
        var favoriteConfiguration = UIButton.Configuration.tinted()
        favoriteConfiguration.title = "Favorite"
        favoriteConfiguration.image = UIImage(systemName: "heart")
        favoriteConfiguration.imagePadding = 8
        favorite.configuration = favoriteConfiguration
        favorite.accessibilityIdentifier = "cat.favorite"
        favorite.addTarget(self, action: #selector(saveCurrent), for: .touchUpInside)
        let actionRow = UIStackView(arrangedSubviews: [nextButton, favorite])
        actionRow.axis = .horizontal; actionRow.spacing = 12; actionRow.distribution = .fillEqually
        discovery.addArrangedSubview(actionRow)
        updateSelection()
    }

    private func makeFavorites() {
        stack(favorites); favorites.isHidden = true
        empty.text = "No favorites yet"; empty.textAlignment = .center; empty.accessibilityIdentifier = "favorites.empty"; empty.isAccessibilityElement = true
        favoriteRows.axis = .vertical; favoriteRows.spacing = 10
        favorites.addArrangedSubview(empty); favorites.addArrangedSubview(favoriteRows)
    }

    private func configureFilterPopover() {
        filterPopover.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.88)
        filterPopover.layer.cornerRadius = 16
        filterPopover.layer.shadowColor = UIColor.black.cgColor
        filterPopover.layer.shadowOpacity = 0.12
        filterPopover.layer.shadowRadius = 12
        filterPopover.layer.shadowOffset = CGSize(width: 0, height: 5)
        filterPopover.translatesAutoresizingMaskIntoConstraints = false
        filterPopover.isHidden = true
        view.addSubview(filterPopover)
        filterPopover.addSubview(filterMenu)
        filterMenu.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            filterPopover.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 14),
            filterPopover.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            filterPopover.widthAnchor.constraint(equalToConstant: 156),
            filterMenu.leadingAnchor.constraint(equalTo: filterPopover.leadingAnchor, constant: 8),
            filterMenu.trailingAnchor.constraint(equalTo: filterPopover.trailingAnchor, constant: -8),
            filterMenu.topAnchor.constraint(equalTo: filterPopover.topAnchor, constant: 8),
            filterMenu.bottomAnchor.constraint(equalTo: filterPopover.bottomAnchor, constant: -8)
        ])
    }

    private func configureCatCard() {
        catCard.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.9)
        catCard.layer.cornerRadius = 28
        catCard.layer.borderWidth = 1
        catCard.layer.borderColor = UIColor.systemPink.withAlphaComponent(0.32).cgColor
        catCard.layer.shadowColor = UIColor.systemPink.cgColor
        catCard.layer.shadowOpacity = 0.12
        catCard.layer.shadowRadius = 18
        catCard.layer.shadowOffset = CGSize(width: 0, height: 8)
        catCardContent.axis = .vertical
        catCardContent.alignment = .fill
        catCardContent.spacing = 10
        catCardContent.translatesAutoresizingMaskIntoConstraints = false
        catCard.addSubview(catCardContent)
        NSLayoutConstraint.activate([
            catCardContent.leadingAnchor.constraint(equalTo: catCard.leadingAnchor, constant: 18),
            catCardContent.trailingAnchor.constraint(equalTo: catCard.trailingAnchor, constant: -18),
            catCardContent.topAnchor.constraint(equalTo: catCard.topAnchor, constant: 18),
            catCardContent.bottomAnchor.constraint(equalTo: catCard.bottomAnchor, constant: -18)
        ])
    }

    private func stack(_ stack: UIStackView) {
        stack.axis = .vertical; stack.spacing = 16; stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        let topInset: CGFloat = stack === discovery ? 132 : 24
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24), stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24), stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: topInset)])
    }
    private func button(_ title: String, id: String, action: Selector) -> UIButton { let b = UIButton(type: .system); configure(b, title, id, action); return b }
    private func configure(_ button: UIButton, _ title: String, _ id: String, _ action: Selector) { button.configuration = .filled(); button.configuration?.title = title; button.accessibilityIdentifier = id; button.addTarget(self, action: action, for: .touchUpInside) }

    @objc private func openDiscovery() { showDiscovery(load: false) }
    @objc private func openFavorites() { filterPopover.isHidden = true; discovery.isHidden = true; favorites.isHidden = false; title = ""; navigationItem.leftBarButtonItem = UIBarButtonItem(customView: discoverNavigationButton); navigationItem.rightBarButtonItem = nil; renderFavorites() }
    private func showDiscovery(load shouldLoad: Bool) { filterPopover.isHidden = true; favorites.isHidden = true; discovery.isHidden = false; title = ""; navigationItem.leftBarButtonItem = UIBarButtonItem(customView: filterButton); navigationItem.rightBarButtonItem = UIBarButtonItem(customView: favoritesNavigationButton); setFavoritesNavigationColor(.label); updateFavoriteAppearance(); if shouldLoad { loadCat() } }
    @objc private func allBreeds() { selectBreed(nil) }
    @objc private func tabby() { selectBreed("tabby") }
    @objc private func siamese() { selectBreed("siamese") }
    @objc private func toggleFilterMenu() { filterPopover.isHidden.toggle(); updateSelection() }
    private func selectBreed(_ breed: String?) { guard selectedBreed != breed else { filterPopover.isHidden = true; updateSelection(); return }; selectedBreed = breed; if let breed { UserDefaults.standard.set(breed, forKey: "catinder.selectedBreed") } else { UserDefaults.standard.removeObject(forKey: "catinder.selectedBreed") }; filterPopover.isHidden = true; updateSelection(); loadCat() }
    private func updateSelection() { let value = selectedBreed ?? "all"; filterButton.configuration?.title = value.capitalized; filterButton.configuration?.image = UIImage(systemName: filterPopover.isHidden ? "chevron.down" : "chevron.up"); filterButton.accessibilityValue = value }
    private func setFavoritesNavigationColor(_ color: UIColor) { favoritesNavigationButton.configuration?.baseForegroundColor = color }

    @objc private func loadCat() {
        guard !loading else { return }
        loading = true; currentCat = nil; spinner.startAnimating(); catCard.isHidden = true; error.isHidden = true; retry.isHidden = true; actions()
        let activeBreed = selectedBreed
        Task { [weak self] in
            do { let cat = try await self?.service.nextCat(breedID: activeBreed); guard let self, let cat else { return }; self.success(cat) }
            catch { self?.failure() }
        }
    }
    private func success(_ cat: Cat) {
        loading = false
        currentCat = cat
        spinner.stopAnimating()
        imageView.image = ImageCache.image(for: cat)
        catCard.isHidden = false
        name.attributedText = fieldText(label: "Name", value: cat.id.capitalized, style: .title2)
        name.accessibilityValue = cat.id
        breed.attributedText = fieldText(label: "Breed", value: cat.breedName, style: .body)
        updateFavoriteAppearance()
        actions()
    }

    private func fieldText(label: String, value: String, style: UIFont.TextStyle) -> NSAttributedString {
        let font = UIFont.preferredFont(forTextStyle: style)
        let text = NSMutableAttributedString(string: "\(label): \(value)", attributes: [.font: font, .foregroundColor: UIColor.label])
        text.addAttribute(.font, value: UIFont.boldSystemFont(ofSize: font.pointSize), range: NSRange(location: 0, length: label.count + 1))
        return text
    }
    private func failure() { loading = false; spinner.stopAnimating(); error.isHidden = false; retry.isHidden = false; actions() }
    private func actions() { nextButton.isEnabled = !loading; favorite.isEnabled = !loading && currentCat != nil; retry.isEnabled = !loading }
    @objc private func saveCurrent() {
        guard let currentCat else { return }
        store.add(currentCat)
        updateFavoriteAppearance()
    }
    private func updateFavoriteAppearance() {
        guard let currentCat else { return }
        let isSaved = store.cats.contains { $0.id == currentCat.id }
        favorite.configuration?.title = isSaved ? "Saved" : "Favorite"
        favorite.configuration?.image = UIImage(systemName: isSaved ? "heart.fill" : "heart")
        favorite.configuration?.baseForegroundColor = isSaved ? .systemPink : .systemBlue
        favorite.configuration?.baseBackgroundColor = isSaved ? .systemPink : .systemBlue
    }

    private func renderFavorites() {
        favoriteRows.arrangedSubviews.forEach { favoriteRows.removeArrangedSubview($0); $0.removeFromSuperview() }
        empty.isHidden = !store.cats.isEmpty
        for cat in store.cats {
            let row = UIStackView(); row.axis = .horizontal; row.alignment = .center; row.spacing = 14
            row.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.88)
            row.layer.cornerRadius = 24
            row.layer.borderWidth = 1
            row.layer.borderColor = UIColor.systemPink.withAlphaComponent(0.28).cgColor
            row.isLayoutMarginsRelativeArrangement = true
            row.layoutMargins = UIEdgeInsets(top: 10, left: 12, bottom: 10, right: 12)
            let avatar = UIButton(type: .custom)
            avatar.layer.cornerRadius = 28
            avatar.clipsToBounds = true
            avatar.widthAnchor.constraint(equalToConstant: 56).isActive = true
            avatar.heightAnchor.constraint(equalToConstant: 56).isActive = true
            avatar.accessibilityIdentifier = "favorite.\(cat.id).avatar"
            let avatarImage = UIImageView(image: ImageCache.image(for: cat))
            avatarImage.contentMode = .scaleAspectFill
            avatarImage.clipsToBounds = true
            avatarImage.translatesAutoresizingMaskIntoConstraints = false
            avatar.addSubview(avatarImage)
            NSLayoutConstraint.activate([
                avatarImage.leadingAnchor.constraint(equalTo: avatar.leadingAnchor),
                avatarImage.trailingAnchor.constraint(equalTo: avatar.trailingAnchor),
                avatarImage.topAnchor.constraint(equalTo: avatar.topAnchor),
                avatarImage.bottomAnchor.constraint(equalTo: avatar.bottomAnchor)
            ])
            avatar.addAction(UIAction { [weak self] _ in self?.showDetail(for: cat) }, for: .touchUpInside)
            let textStack = UIStackView(); textStack.axis = .vertical; textStack.spacing = 3
            let label = UILabel(); label.text = cat.id.capitalized; label.font = .preferredFont(forTextStyle: .headline); label.accessibilityIdentifier = "favorite.\(cat.id)"; label.accessibilityValue = cat.id; label.isAccessibilityElement = true
            let subtitle = UILabel(); subtitle.text = cat.breedName; subtitle.font = .preferredFont(forTextStyle: .subheadline); subtitle.textColor = .secondaryLabel
            textStack.addArrangedSubview(label); textStack.addArrangedSubview(subtitle)
            let remove = UIButton(type: .system)
            var removeConfiguration = UIButton.Configuration.plain()
            removeConfiguration.image = UIImage(systemName: "trash")
            removeConfiguration.baseForegroundColor = .systemPink
            remove.configuration = removeConfiguration
            remove.accessibilityLabel = "Remove \(cat.id)"
            remove.accessibilityIdentifier = "favorite.remove.\(cat.id)"
            remove.widthAnchor.constraint(equalToConstant: 40).isActive = true
            remove.heightAnchor.constraint(equalToConstant: 40).isActive = true
            remove.addAction(UIAction { [weak self] _ in self?.store.remove(cat.id); self?.renderFavorites() }, for: .touchUpInside)
            row.addArrangedSubview(avatar); row.addArrangedSubview(textStack); row.addArrangedSubview(remove); favoriteRows.addArrangedSubview(row)
        }
    }

    private func showDetail(for cat: Cat) {
        navigationController?.pushViewController(CatDetailViewController(cat: cat), animated: true)
    }
}

@MainActor
private final class CatDetailViewController: UIViewController {
    private let cat: Cat
    init(cat: Cat) { self.cat = cat; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError() }
    override func viewDidLoad() {
        super.viewDidLoad()
        title = ""
        view.backgroundColor = .systemBackground
        let image = UIImageView(image: ImageCache.image(for: cat))
        image.tintColor = .systemOrange; image.contentMode = .scaleAspectFill; image.clipsToBounds = true; image.layer.cornerRadius = 22
        let name = detailLabel(title: "Name", value: cat.id.capitalized, textStyle: .title2)
        let breed = detailLabel(title: "Breed", value: cat.breedName, textStyle: .body)
        let stack = UIStackView(arrangedSubviews: [image, name, breed]); stack.axis = .vertical; stack.alignment = .leading; stack.spacing = 14; stack.translatesAutoresizingMaskIntoConstraints = false
        let card = UIView(); card.backgroundColor = .clear; card.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack); view.addSubview(card)
        NSLayoutConstraint.activate([
            card.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 26),
            card.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -26),
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 22),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -22),
            image.widthAnchor.constraint(equalTo: stack.widthAnchor),
            image.heightAnchor.constraint(equalToConstant: 210)
        ])
    }

    private func detailLabel(title: String, value: String, textStyle: UIFont.TextStyle) -> UILabel {
        let font = UIFont.preferredFont(forTextStyle: textStyle)
        let result = UILabel()
        result.attributedText = NSAttributedString(
            string: "\(title): \(value)",
            attributes: [.font: font, .foregroundColor: UIColor.label]
        )
        result.setContentCompressionResistancePriority(.required, for: .vertical)
        let labelRange = NSRange(location: 0, length: title.count + 1)
        let bold = UIFont.boldSystemFont(ofSize: font.pointSize)
        let attributed = NSMutableAttributedString(attributedString: result.attributedText!)
        attributed.addAttribute(.font, value: bold, range: labelRange)
        result.attributedText = attributed
        return result
    }
}

private enum ImageCache {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(for cat: Cat) -> UIImage? {
        if let cached = cache.object(forKey: cat.id as NSString) { return cached }
        let image = UIImage(named: cat.id) ?? UIImage(systemName: cat.imageName)
        if let image { cache.setObject(image, forKey: cat.id as NSString) }
        return image
    }
}

@MainActor
private final class FavoritesStore {
    private static let key = "catinder.favorites"
    private(set) var cats: [Cat] = []
    init() { if let data = UserDefaults.standard.data(forKey: Self.key), let stored = try? JSONDecoder().decode([Cat].self, from: data) { cats = stored } }
    func add(_ cat: Cat) { guard !cats.contains(where: { $0.id == cat.id }) else { return }; cats.append(cat); persist() }
    func remove(_ id: String) { cats.removeAll { $0.id == id }; persist() }
    static func reset() { UserDefaults.standard.removeObject(forKey: key) }
    private func persist() { UserDefaults.standard.set(try? JSONEncoder().encode(cats), forKey: Self.key) }
}
