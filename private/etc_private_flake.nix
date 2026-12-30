{
  outputs = _: {
    lib.identity = {
      username = "USER HERE";
      hostname = "HOSTNAME HERE";
      machine = "LAPTOP / DESKTOP HERE"; 
      syncthing.phone = "DEVICE ID HERE";
      syncthing.desktop = "DEVICE ID HERE";
      syncthing.laptop = "DEVICE ID HERE";
      git = {
        name = "NAME HERE";
        email = "EMAIL HERE";
      };
    };
  };
}
