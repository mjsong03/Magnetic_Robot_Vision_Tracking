function magnet = MagnetModel()

% 자석 치수

diameter = 9; % mm
radius   = diameter / 2;

height = 12; % mm
halfHeight = height / 2;

nTheta = 100;
nZ = 100;

filletR = 0.4;  % mm

% 모서리를 둥글게 처리한 원통

theta = linspace(0, 2*pi, nTheta);
z = linspace(-halfHeight, halfHeight, nZ);

rProfile = radius * ones(size(z));

for i = 1:length(z)

    zi = z(i);

    if zi > halfHeight - filletR

        dz = zi - (halfHeight - filletR);

        rProfile(i) = radius - filletR + sqrt(max(0, filletR^2 - dz^2));

    elseif zi < -halfHeight + filletR

        dz = zi - (-halfHeight + filletR);

        rProfile(i) = radius - filletR + sqrt(max(0, filletR^2 - dz^2));
    end
end

[Theta, Z] = meshgrid(theta, z);

R = repmat(rProfile', 1, nTheta);

X = R .* cos(Theta);
Y = R .* sin(Theta);

% 합성 이미지마다 각 극의 색을 조금씩 바꾼다.

redColor = [ 0.97 + 0.03*rand, 0.0 + 0.05*rand, 0.00 + 0.05*rand ];

blackLevel = 0.0 + 0.08*rand;

blackColor = [
    blackLevel, blackLevel, blackLevel
];

C = zeros(size(X,1), size(X,2), 3);

for i = 1:size(Z,1)

    if Z(i,1) >= 0

        C(i,:,1) = redColor(1);
        C(i,:,2) = redColor(2);
        C(i,:,3) = redColor(3);

    else

        C(i,:,1) = blackColor(1);
        C(i,:,2) = blackColor(2);
        C(i,:,3) = blackColor(3);
    end
end

capRadius = radius - filletR;

thetaCap = linspace(0, 2*pi, nTheta+1);

xc = capRadius * cos(thetaCap);
yc = capRadius * sin(thetaCap);

magnet.X = X;
magnet.Y = Y;
magnet.Z = Z;

magnet.xc = xc;
magnet.yc = yc;

magnet.C = C;

magnet.redColor = redColor;
magnet.blackColor = blackColor;

magnet.halfHeight = halfHeight;

magnet.radius = radius;
magnet.height = height;
magnet.filletR = filletR;

end
