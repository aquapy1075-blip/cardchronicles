-- Let the game restore its own HUD, focus, blur and input when closing Dungeon.
-- Closing the menu does not issue a dungeon action or abandon the active run.
return function(renderer)
    local hidden = false
    return function(hide, native, watching)
        if hide then
            hidden = true
            if native.IsOpen() then native.Close() end
            if renderer.GetFullscreenSlot() == 3 then renderer.Hide(3) end
        elseif hidden then
            hidden = false
            if watching and not native.IsOpen() then native.Open() end
        end
    end
end
