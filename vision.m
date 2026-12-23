clear;
clc;
close all;

%% 자석 모델 생성

magnet = MagnetModel();

%% 축별 회전각 무작위 설정

rx = 360*rand;
ry = 360*rand;
rz = 360*rand;

rotated = MagnetRotation(magnet,rx,ry,rz);

%% 자석의 방향 벡터

n0 = [0;0;1];

nVec = rotated.R * n0;

figure;
hold on;
axis equal;
grid on;

surf( rotated.X, rotated.Y, rotated.Z, magnet.C, 'FaceColor','texturemap', 'EdgeColor','none');

fill3( rotated.xTop, rotated.yTop, rotated.zTop, magnet.redColor, 'EdgeColor','none');

fill3( rotated.xBottom, rotated.yBottom, rotated.zBottom, magnet.blackColor, 'EdgeColor','none');

quiver3( 0,0,0, nVec(1)*8, nVec(2)*8, nVec(3)*8, 0, 'b', 'LineWidth',2);

xlabel('X [mm]');
ylabel('Y [mm]');
zlabel('Z [mm]');

xlim([-8 8]);
ylim([-8 8]);
zlim([-8 8]);

view(45,25);

camlight;
lighting gouraud;

fprintf('rx = %.2f\n',rx);
fprintf('ry = %.2f\n',ry);
fprintf('rz = %.2f\n',rz);

fprintf('n = [%.3f %.3f %.3f]\n', nVec(1),nVec(2),nVec(3));
