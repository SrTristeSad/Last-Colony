// SPDX-License-Identifier: GPL-3.0-or-later
#ifndef LC_INFECTED_HPP
#define LC_INFECTED_HPP
#include <components/esm/refid.hpp>
namespace lc::actor
{
    inline const char* infectedModel(const ESM::RefId& id)
    {
        if (id==ESM::RefId::stringRefId("lc_infected_a")) return "lastcolony/actors/infected-wanderer.dae";
        if (id==ESM::RefId::stringRefId("lc_infected_b")) return "lastcolony/actors/infected-alert.dae";
        if (id==ESM::RefId::stringRefId("lc_infected_c")) return "lastcolony/actors/infected-heavy.dae";
        return nullptr;
    }
}
#endif
