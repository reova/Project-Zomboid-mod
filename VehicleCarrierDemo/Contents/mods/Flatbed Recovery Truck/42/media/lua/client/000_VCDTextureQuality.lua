-- Load this mod's HD atlas through the ordinary texture cache before model loading.
-- ModelManager adds 128/256 (model-size limits); getTexture does not add those flags.
-- The cache is keyed by pathname, so subsequent model requests reuse this full-size asset.
VCDTextureQuality={path='media/textures/Vehicles/VCD_SourceAtlasHD.png'}
VCDTextureQuality.texture=getTexture(VCDTextureQuality.path)
Events.OnGameStart.Add(function()
    local tex=VCDTextureQuality.texture
    if tex then
        print('[VCD-texture] atlas='..tex:getWidth()..'x'..tex:getHeight()..' expected=8192x8192')
    else
        print('[VCD-texture] HD atlas failed to load')
    end
end)
