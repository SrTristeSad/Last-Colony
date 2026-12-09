-- SPDX-License-Identifier: GPL-3.0-or-later
local ui = require('openmw.ui')

return {
    eventHandlers = {
        LastColonyCraftMessage = function(data)
            if type(data) == 'table' and type(data.text) == 'string' then
                ui.showMessage(data.text)
            end
        end,
    },
}
