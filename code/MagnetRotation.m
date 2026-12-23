function rotated = MagnetRotation(magnet, rx, ry, rz)

Rx = [
    1 0 0;
    0 cosd(rx) -sind(rx);
    0 sind(rx) cosd(rx)
];

Ry = [
    cosd(ry) 0 sind(ry);
    0 1 0;
    -sind(ry) 0 cosd(ry)
];

Rz = [
    cosd(rz) -sind(rz) 0;
    sind(rz) cosd(rz) 0;
    0 0 1
];

Rmat = Rz * Ry * Rx;

% 원통 옆면 회전

P = [
    magnet.X(:)';
    magnet.Y(:)';
    magnet.Z(:)'
];

Pr = Rmat * P;

rotated.X = reshape(Pr(1,:),size(magnet.X));
rotated.Y = reshape(Pr(2,:),size(magnet.Y));
rotated.Z = reshape(Pr(3,:),size(magnet.Z));

% 윗면

Ptop = [
    magnet.xc;
    magnet.yc;
    magnet.halfHeight*ones(size(magnet.xc))
];

Ptop = Rmat * Ptop;

rotated.xTop = Ptop(1,:);
rotated.yTop = Ptop(2,:);
rotated.zTop = Ptop(3,:);

% 아랫면

Pbottom = [
    magnet.xc;
    magnet.yc;
    -magnet.halfHeight*ones(size(magnet.xc))
];

Pbottom = Rmat * Pbottom;

rotated.xBottom = Pbottom(1,:);
rotated.yBottom = Pbottom(2,:);
rotated.zBottom = Pbottom(3,:);

rotated.R = Rmat;

end
