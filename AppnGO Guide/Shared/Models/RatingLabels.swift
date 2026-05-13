import Foundation

enum DishRating: Int, CaseIterable {
    case inedible    = 1
    case weak        = 2
    case okay        = 3
    case tasty       = 4
    case outstanding = 5

    var label: String {
        switch self {
        case .inedible:    return "Inedible"
        case .weak:        return "Poor"
        case .okay:        return "Average"
        case .tasty:       return "Tasty"
        case .outstanding: return "Outstanding"
        }
    }

    var hint: String {
        switch self {
        case .inedible:    return "Couldn't eat it"
        case .weak:        return "Tasteless, disappointing"
        case .okay:        return "Ate it, won't remember"
        case .tasty:       return "Enjoyed it"
        case .outstanding: return "Want it again"
        }
    }
}

enum VenueAuthorRating: Int, CaseIterable {
    case neverReturn  = 1
    case disappointed = 2
    case meh          = 3
    case recommend    = 4
    case mustVisit    = 5

    var label: String {
        switch self {
        case .neverReturn:  return "Won't Return"
        case .disappointed: return "Disappointing"
        case .meh:          return "So-So"
        case .recommend:    return "Recommend"
        case .mustVisit:    return "Must Visit"
        }
    }

    var hint: String {
        switch self {
        case .neverReturn:  return "Total disappointment"
        case .disappointed: return "Expected better"
        case .meh:          return "Nothing special"
        case .recommend:    return "Worth a visit, liked it"
        case .mustVisit:    return "One of the best, go there"
        }
    }
}

enum CleanlinessRating: Int, CaseIterable {
    case lookAway    = 1
    case lacksDesire = 2
    case tolerable   = 3
    case clean       = 4
    case immaculate  = 5

    var label: String {
        switch self {
        case .lookAway:    return "Don't Look"
        case .lacksDesire: return "Lacking"
        case .tolerable:   return "Tolerable"
        case .clean:       return "Clean"
        case .immaculate:  return "Immaculate"
        }
    }

    var hint: String {
        switch self {
        case .lookAway:    return "Visible dirt, unsanitary"
        case .lacksDesire: return "Noticeable untidiness"
        case .tolerable:   return "Average level, no complaints"
        case .clean:       return "Pleasant atmosphere, tidy"
        case .immaculate:  return "Spotless, want to return"
        }
    }
}
