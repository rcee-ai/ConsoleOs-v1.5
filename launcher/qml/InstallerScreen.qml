import QtQuick
Item {
 id: root
 property var disks: []
 property int selected: 0
 property int regionSelected: 0
 property int stage: 0
 property string message: "Scanning internal drives..."
 property string logLine: ""
 property string target: ""
 property string mode: "free"
 property int startSector: 0
 property int endSector: 0
 property bool success: false
 property var disk: disks.length ? disks[selected] : ({})
 property var regions: disk.free_regions || []
 readonly property var hints: stage===0 ? [{b:"A",t:"Choose drive"},{b:"Y",t:"Refresh"},{b:"B",t:"Back"}] : stage===1 || stage===2 ? [{b:"A",t:"Continue"},{b:"B",t:"Back"}] : stage===3 ? [{b:"A",t:"Confirm install"},{b:"B",t:"Cancel"}] : stage===5 ? [{b:"A",t:"Finish"}] : []
 signal closed()
 function reset(){stage=0;selected=0;regionSelected=0;target="";success=false;message="Scanning internal drives...";backend.scanInstallDisks()}
 function startInstall(){stage=4;message="Preparing installation...";backend.installHexplay(target,mode,startSector,endSector)}
 function handleKey(k){
  if(stage===0){
   if(k===Qt.Key_Up&&selected>0)selected--
   else if(k===Qt.Key_Down&&selected<disks.length-1)selected++
   else if(k===Qt.Key_Y)backend.scanInstallDisks()
   else if((k===Qt.Key_Return||k===Qt.Key_Enter)&&disks.length){target=disks[selected].device;stage=1}
   else if(k===Qt.Key_Escape||k===Qt.Key_Left)closed()
  }else if(stage===1){
   if(k===Qt.Key_Up||k===Qt.Key_Down)mode=mode==="free"?"erase":"free"
   else if(k===Qt.Key_Return||k===Qt.Key_Enter){if(mode==="free"){regionSelected=0;stage=2}else{startSector=0;endSector=0;stage=3}}
   else if(k===Qt.Key_Escape||k===Qt.Key_Left)stage=0
  }else if(stage===2){
   if(k===Qt.Key_Up&&regionSelected>0)regionSelected--
   else if(k===Qt.Key_Down&&regionSelected<regions.length-1)regionSelected++
   else if((k===Qt.Key_Return||k===Qt.Key_Enter)&&regions.length){startSector=regions[regionSelected].start_sector;endSector=regions[regionSelected].end_sector;stage=3}
   else if(k===Qt.Key_Escape||k===Qt.Key_Left)stage=1
  }else if(stage===3){
   if(k===Qt.Key_Return||k===Qt.Key_Enter)startInstall()
   else if(k===Qt.Key_Escape||k===Qt.Key_Left)stage=mode==="free"?2:1
  }else if(stage===5&&(k===Qt.Key_Return||k===Qt.Key_Enter||k===Qt.Key_Escape))closed()
 }
 Connections {
  target: backend
  function onInstallerDisks(found){root.disks=found;root.selected=Math.min(root.selected,Math.max(0,found.length-1));root.message=found.length?"Choose an internal drive. The live USB is excluded.":"No eligible internal drive found."}
  function onInstallerLog(line){root.logLine=line;if(root.stage===0&&(line.startsWith("Could not")||line.startsWith("Error")))root.message=line}
  function onInstallerDone(ok,msg){root.success=ok;root.message=msg;root.stage=5}
 }
 Column {
  anchors.fill: parent
  spacing: Theme.px(12)
  Text{text:"Install Hexplay";font.family:Theme.family;font.pixelSize:Theme.px(42);font.bold:true;color:Theme.text}
  Text{text:"Choose where Hexplay will be installed";font.family:Theme.family;font.pixelSize:Theme.px(20);color:Theme.dim}
  Text{visible:root.stage===0;text:root.message;wrapMode:Text.WordWrap;font.family:Theme.family;font.pixelSize:Theme.px(18);color:Theme.faint}
  ListView {
   visible:root.stage===0;model:root.disks;clip:true;width:parent.width;height:Theme.px(280);spacing:Theme.px(7)
   delegate:Rectangle {
    required property var modelData
    required property int index
    width:ListView.view.width;height:Theme.px(66);radius:10
    color:index===root.selected?Theme.panelStrong:Theme.panel
    border.width:index===root.selected?2:0;border.color:Theme.info
    Column{anchors{left:parent.left;verticalCenter:parent.verticalCenter;leftMargin:Theme.px(16)}
     Text{text:modelData.device+" • "+modelData.size;color:Theme.text;font.family:Theme.family;font.pixelSize:Theme.px(20);font.bold:true}
     Text{text:modelData.model+" • "+modelData.transport;color:Theme.faint;font.family:Theme.family;font.pixelSize:Theme.px(14)}
    }
   }
  }
  Column{visible:root.stage===1;spacing:Theme.px(12)
   Text{text:"SELECT INSTALLATION TYPE";color:Theme.text;font.family:Theme.family;font.pixelSize:Theme.px(24);font.bold:true}
   Rectangle{width:parent.width;height:Theme.px(70);radius:10;color:root.mode==="free"?Theme.panelStrong:Theme.panel;border.width:root.mode==="free"?2:0;border.color:Theme.info
    Column{anchors.centerIn:parent
     Text{text:"Install into unallocated space";color:Theme.text;font.family:Theme.family;font.pixelSize:Theme.px(19);font.bold:true}
     Text{text:"Preserve existing partitions and files";color:Theme.faint;font.family:Theme.family;font.pixelSize:Theme.px(14)}
    }
   }
   Rectangle{width:parent.width;height:Theme.px(70);radius:10;color:root.mode==="erase"?Theme.panelStrong:Theme.panel;border.width:root.mode==="erase"?2:0;border.color:Theme.bad
    Column{anchors.centerIn:parent
     Text{text:"Erase entire drive";color:Theme.text;font.family:Theme.family;font.pixelSize:Theme.px(19);font.bold:true}
     Text{text:"Delete every partition and file on "+root.target;color:Theme.faint;font.family:Theme.family;font.pixelSize:Theme.px(14)}
    }
   }
   Text{text:"Use Up/Down to switch modes, then press A.";color:Theme.dim;font.family:Theme.family;font.pixelSize:Theme.px(15)}
  }
  Column{visible:root.stage===2;spacing:Theme.px(8)
   Text{text:"CHOOSE AN UNALLOCATED REGION";color:Theme.text;font.family:Theme.family;font.pixelSize:Theme.px(23);font.bold:true}
   Text{text:"These are free regions on "+root.target+", not total disk capacity.";color:Theme.faint;font.family:Theme.family;font.pixelSize:Theme.px(16)}
   ListView{model:root.regions;clip:true;width:parent.width;height:Theme.px(235);spacing:Theme.px(7)
    delegate:Rectangle{required property var modelData;required property int index;width:ListView.view.width;height:Theme.px(58);radius:9;color:index===root.regionSelected?Theme.panelStrong:Theme.panel;border.width:index===root.regionSelected?2:0;border.color:Theme.info
     Column{anchors.centerIn:parent
      Text{text:modelData.size+" unallocated";color:Theme.text;font.family:Theme.family;font.pixelSize:Theme.px(19);font.bold:true}
      Text{text:"Sectors "+modelData.start_sector+" to "+modelData.end_sector;color:Theme.faint;font.family:Theme.family;font.pixelSize:Theme.px(13)}
     }
    }
   }
   Text{visible:root.regions.length===0;text:"No free region of at least 32 GB. Go back to choose erase entire drive.";color:Theme.faint;font.family:Theme.family;font.pixelSize:Theme.px(15);wrapMode:Text.WordWrap}
  }
  Column{visible:root.stage===3;spacing:Theme.px(12)
   Text{text:root.mode==="erase"?"FINAL WARNING: ERASE ENTIRE DRIVE":"CONFIRM FREE-SPACE INSTALL";color:root.mode==="erase"?Theme.bad:Theme.text;font.family:Theme.family;font.pixelSize:Theme.px(24);font.bold:true}
   Text{text:root.mode==="erase"?"Every partition and all files on "+root.target+" will be permanently deleted. Verify the drive before proceeding.":"Hexplay will create and format partitions only inside the selected unallocated region on "+root.target+". Existing partitions are intended to remain untouched. Sectors: "+root.startSector+" to "+root.endSector+".";color:Theme.text;wrapMode:Text.WordWrap;font.family:Theme.family;font.pixelSize:Theme.px(18)}
   Text{text:"Press A to begin. Press B to cancel.";color:Theme.faint;font.family:Theme.family;font.pixelSize:Theme.px(16)}
  }
  Column{visible:root.stage===4||root.stage===5;spacing:Theme.px(10)
   Text{text:root.stage===4?"Installing Hexplay...":(root.success?"Installation complete":"Installation needs attention");color:root.success?Theme.good:Theme.text;font.family:Theme.family;font.pixelSize:Theme.px(27);font.bold:true}
   Text{text:root.message;color:Theme.faint;wrapMode:Text.WordWrap;font.family:Theme.family;font.pixelSize:Theme.px(17)}
   Text{text:root.logLine;color:Theme.dim;wrapMode:Text.WrapAnywhere;font.family:Theme.family;font.pixelSize:Theme.px(13)}
  }
  Text{visible:root.stage===0&&root.disks.length>0;text:"Boot mode: "+root.disks[0].boot_mode+" • Live USB excluded";color:Theme.dim;font.family:Theme.family;font.pixelSize:Theme.px(15)}
 }
}
