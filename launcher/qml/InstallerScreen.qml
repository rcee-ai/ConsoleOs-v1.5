import QtQuick
Item {
 id: root
 property var disks: []
 property int selected: 0
 property int stage: 0
 property string message: "Checking available drives..."
 property string logLine: ""
 property string target: ""
 property bool success: false
 readonly property var hints: stage===0 ? [{b:"A",t:"Select drive"},{b:"Y",t:"Refresh"},{b:"B",t:"Back"}] : stage===1 ? [{b:"A",t:"Install in free space"},{b:"B",t:"Cancel"}] : stage===3 ? [{b:"A",t:"Finish"}] : []
 signal closed()
 function reset(){stage=0;selected=0;target="";success=false;message="Checking available drives...";backend.scanInstallDisks()}
 function handleKey(k){
  if(stage===0){
   if(k===Qt.Key_Up&&selected>0)selected--
   else if(k===Qt.Key_Down&&selected<disks.length-1)selected++
   else if(k===Qt.Key_Y)backend.scanInstallDisks()
   else if((k===Qt.Key_Return||k===Qt.Key_Enter)&&disks.length){target=disks[selected].device;stage=1}
   else if(k===Qt.Key_Escape||k===Qt.Key_Left)closed()
  }else if(stage===1){
   if(k===Qt.Key_Return||k===Qt.Key_Enter){stage=2;message="Preparing safe installation...";backend.installHexplay(target)}
   else if(k===Qt.Key_Escape||k===Qt.Key_Left)stage=0
  }else if(stage===3&&(k===Qt.Key_Return||k===Qt.Key_Enter||k===Qt.Key_Escape))closed()
 }
 Connections{
  target:backend
  function onInstallerDisks(found){root.disks=found;root.selected=Math.min(root.selected,Math.max(0,found.length-1));root.message=found.length?"Select the internal drive containing the unallocated Hexplay space. Existing partitions are preserved.":"No GPT disk with at least 32 GiB of unallocated space was found. Check the drive and partition layout."}
  function onInstallerLog(line){
   root.logLine=line
   if(root.stage===0 && (line.startsWith("Could not") || line.startsWith("Administrator") || line.startsWith("Error")))
    root.message=line
  }
  function onInstallerDone(ok,msg){root.success=ok;root.message=msg;root.stage=3}
 }
 Column{
  anchors.fill:parent;spacing:Theme.px(16)
  Text{text:"Install Hexplay";font.family:Theme.family;font.pixelSize:Theme.px(46);font.bold:true;color:Theme.text}
  Text{text:"Install into unallocated HDD/SSD space";font.family:Theme.family;font.pixelSize:Theme.px(22);color:Theme.dim}
  Text{visible:root.stage===0;text:root.message;wrapMode:Text.WordWrap;font.family:Theme.family;font.pixelSize:Theme.px(19);color:Theme.faint}
  ListView{
   visible:root.stage===0;model:root.disks;clip:true;width:parent.width;height:Theme.px(300);spacing:Theme.px(8)
   delegate:Rectangle{
    required property var modelData;required property int index
    width:ListView.view.width;height:Theme.px(76);radius:Theme.px(12)
    color:index===root.selected?Theme.panelStrong:Theme.panel
    border.width:index===root.selected?2:0;border.color:Theme.info
    Column{anchors{left:parent.left;verticalCenter:parent.verticalCenter;leftMargin:Theme.px(18)}
     Text{text:modelData.device+"  •  "+modelData.size;color:Theme.text;font.family:Theme.family;font.pixelSize:Theme.px(21);font.bold:true}
     Text{text:modelData.model+"  •  "+modelData.free_space;color:Theme.faint;font.family:Theme.family;font.pixelSize:Theme.px(15)}
    }
   }
  }
  Column{visible:root.stage===1;spacing:Theme.px(14)
   Text{text:"SAFE PARTITION INSTALL";color:Theme.good;font.family:Theme.family;font.pixelSize:Theme.px(25);font.bold:true}
   Text{text:"Target: "+root.target+"\nAvailable: "+(root.disks[root.selected]?root.disks[root.selected].free_space:"verified free space")+"\nHexplay will create its BIOS boot and Linux root partitions only inside the unallocated area. Existing Windows, EFI, recovery and data partitions will not be formatted or deleted.";color:Theme.text;wrapMode:Text.WordWrap;font.family:Theme.family;font.pixelSize:Theme.px(20)}
   Text{text:"Boot compatibility: this installer is running in Legacy BIOS mode. A Windows installation that requires UEFI cannot boot on a Legacy-only PC, even though its partitions will be preserved.";color:Theme.faint;wrapMode:Text.WordWrap;font.family:Theme.family;font.pixelSize:Theme.px(16)}
  }
  Column{visible:root.stage===2||root.stage===3;spacing:Theme.px(12)
   Text{text:root.stage===2?"Installing Hexplay...":(root.success?"Installation complete":"Installation needs attention");color:root.success?Theme.good:Theme.text;font.family:Theme.family;font.pixelSize:Theme.px(28);font.bold:true}
   Text{text:root.message;color:Theme.faint;wrapMode:Text.WordWrap;font.family:Theme.family;font.pixelSize:Theme.px(18)}
   Text{text:root.logLine;color:Theme.dim;wrapMode:Text.WrapAnywhere;font.family:Theme.family;font.pixelSize:Theme.px(14)}
  }
  Text{visible:root.stage===0&&root.disks.length>0;text:"Boot mode: "+root.disks[0].boot_mode+"  •  Minimum unallocated space: 32 GiB";color:Theme.dim;font.family:Theme.family;font.pixelSize:Theme.px(16)}
  Text{visible:root.stage===3&&!root.success;text:"Detailed log: /var/log/hexplay-installer.log. Existing non-Hexplay partitions are preserved.";color:Theme.faint;wrapMode:Text.WordWrap;font.family:Theme.family;font.pixelSize:Theme.px(16)}
 }
}
