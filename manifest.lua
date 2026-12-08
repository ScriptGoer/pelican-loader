-- Declarative exact-place routes; kept inline in loader.lua to avoid an extra request.
-- Threshold universe is unverified. Each game retains its own pinned module release.
return {
    Schema = 3,
    LoaderVersion = "PELICAN_LOADER_V3",
    PlatformUI = "PELICAN_UI_V1",
    DefaultRef = "9379ad2e89c11d7caa648aa8a51c545c749b817f",
    BaseUrl = "https://raw.githubusercontent.com/ScriptGoer/pelican-loader",
    ObservedFF3Universe = 9908641400,
    Places = {
        [82866880824588] = {
            Name = "FF3 live", Game = "FF3", Ref = "9379ad2e89c11d7caa648aa8a51c545c749b817f",
            Path = "games/ff3/auto_qb.lua", Version = "PELICAN_FF3_V28",
            Experimental = true, Policy = "LIVE_HUMAN_TEAMMATES",
        },
        [81310542478972] = {
            Name = "FF3 practice", Game = "FF3", Ref = "9379ad2e89c11d7caa648aa8a51c545c749b817f",
            Path = "games/ff3/practice.lua", Version = "PELICAN_FF3_PRACTICE_V28",
            Experimental = true, Policy = "PRACTICE_OPT_IN_AUTO_TEAMLESS",
        },
        [78453398695059] = {
            Name = "Threshold lobby", Game = "Threshold", Ref = "9379ad2e89c11d7caa648aa8a51c545c749b817f",
            Path = "games/threshold/init.lua", Version = "PELICAN_THRESHOLD_V1",
            Experimental = true, Policy = "THRESHOLD_OPT_IN_LOBBY",
        },
        [129085487311457] = {
            Name = "Threshold Chase", Game = "Threshold", Ref = "9379ad2e89c11d7caa648aa8a51c545c749b817f",
            Path = "games/threshold/init.lua", Version = "PELICAN_THRESHOLD_V1",
            Experimental = true, Policy = "THRESHOLD_PHASE_AWARE_CHASE",
        },
    },
}

