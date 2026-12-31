"
I am Linux as a host.

I am chosen for a Unix that has a Linux /proc ({{gtMethod:GtLLinuxHost class>>#runsOn:}}); a BSD has none and gets an unknown host rather than one whose every process looks dead. My file system is case sensitive. My services: {{gtClass:GtLLinuxProcesses}} (processes from /proc), {{gtClass:GtLLinuxFiles}} (bsdtar or unzip, cp --reflink=auto, curl or wget), {{gtClass:GtLLinuxLayout}} (the VM in bin/) and the account's home read at the Linux place in the user database. My programs are found through the PATH ({{gtMethod:GtLHost>>#programNamed:usually:}}), so a system that keeps them elsewhere than /bin and /usr/bin, such as NixOS, runs them too.

The examples check me on fakes (a /proc in memory, fake hosts); I am not checked on a Linux machine.
"
Class {
	#name : 'GtLLinuxHost',
	#superclass : 'GtLPosixHost',
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'testing' }
GtLLinuxHost class >> runsOn: anOSPlatform [
	"A Unix with a Linux /proc; a BSD has none, and gets a host without capabilities rather than one whose every process looks dead."

	^ anOSPlatform isUnix
		and: [ anOSPlatform isMacOS not and: [ (FileSystem disk root / 'proc' / 'self' / 'stat') exists ] ]
]

{ #category : 'accessing' }
GtLLinuxHost class >> systemName [
	^ 'Linux'
]

{ #category : 'testing' }
GtLLinuxHost >> isCaseSensitive [
	^ true
]

{ #category : 'services' }
GtLLinuxHost >> newAccount [
	^ GtLAccountService new passwordHomeOffset: 32
]

{ #category : 'services' }
GtLLinuxHost >> newFiles [
	^ GtLLinuxFiles new
]

{ #category : 'services' }
GtLLinuxHost >> newLayout [
	^ GtLLinuxLayout new
]

{ #category : 'services' }
GtLLinuxHost >> newProcesses [
	^ GtLLinuxProcesses new
]
