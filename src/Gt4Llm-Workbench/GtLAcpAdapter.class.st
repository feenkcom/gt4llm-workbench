"
I am the ACP adapter an ACP launch needs: an npm package with a pinned version, installed once per version for all work sessions of a workbench under downloads/acp/<package>@<version>. One operation installs under a GtLSingleFlight (an owned lock that names it; the lock of a dead install is taken over); npm writes into a .partial directory, which gets its completion marker last and is renamed into place, so a partial install is never taken as installed. Nothing of me is in an agent folder. The install timeout is the workbench setting adapterInstallTimeout.
"
Class {
	#name : 'GtLAcpAdapter',
	#superclass : 'Object',
	#instVars : [
		'packageName',
		'version'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAcpAdapter class >> claudeAgentAcp [
	"The version the ACP profile pins, probed live on 2026-12-02."

	^ self packageName: '@agentclientprotocol/claude-agent-acp' version: '0.114.0'
]

{ #category : 'instance creation' }
GtLAcpAdapter class >> codexAcp [
	"The version the Codex ACP profiles pin; Gt4Llm-ACP names the package without a version."

	^ self packageName: '@agentclientprotocol/codex-acp' version: '2.14.1'
]

{ #category : 'instance creation' }
GtLAcpAdapter class >> packageName: aPackageName version: aVersion [
	^ self new setPackageName: aPackageName version: aVersion
]

{ #category : 'accessing' }
GtLAcpAdapter >> binaryName [
	^ packageName copyAfterLast: $/
]

{ #category : 'accessing' }
GtLAcpAdapter >> directoryIn: aWorkSession [
	"One shared, immutable install per pinned version for all work sessions of the workbench: nothing of the adapter is in an agent folder."

	^ aWorkSession workbench layout downloadsDirectory / 'acp'
		resolveString: self installName
]

{ #category : 'accessing' }
GtLAcpAdapter >> executableIn: aWorkSession [
	^ self executableUnder: (self directoryIn: aWorkSession)
]

{ #category : 'accessing' }
GtLAcpAdapter >> executableUnder: aDirectory [
	^ aDirectory / 'node_modules' / '.bin' / self binaryName
]

{ #category : 'provisioning' }
GtLAcpAdapter >> installCommandInto: aDirectory [
	^ (GtLCommand
		executable: 'npm'
		arguments: {'install'.
				'--no-save'.
				'--no-audit'.
				'--no-fund'.
				'--prefix'.
				aDirectory fullName.
				self installName})
		logFile: aDirectory / 'install.log';
		yourself
]

{ #category : 'provisioning' }
GtLAcpAdapter >> installIn: aWorkSession step: aStep [
	"npm installs into a partial directory; it is verified, gets its marker last and is renamed into place."

	| aPartial anExitFile anExitCode |
	aPartial := self partialDirectoryIn: aWorkSession.
	aPartial
		ensureDeleteAll;
		ensureCreateDirectory.
	(self directoryIn: aWorkSession) ensureDeleteAll.
	anExitFile := aPartial / 'install.exit'.
	aStep message: 'npm install ' , self installName.
	anExitCode := aStep
			runLong: (self installCommandInto: aPartial)
			exitCodeFile: anExitFile
			timeout: aWorkSession workbench settings adapterInstallTimeout
			progress: [  ].
	anExitCode = 0
		ifFalse: [ self
				error: 'npm install of ' , self installName , ' failed with exit code '
						, anExitCode printString , ' (see ' , (aPartial / 'install.log') fullName
						, ')' ].
	((self installedVersionUnder: aPartial) = version
		and: [ (self executableUnder: aPartial) exists ])
		ifFalse: [ self error: 'npm did not install ' , self installName ].
	anExitFile ensureDelete.
	aPartial / self markerName
		writeStreamDo: [ :aStream | aStream nextPutAll: version ].
	aPartial moveTo: (self directoryIn: aWorkSession).
	aStep message: 'installed ' , (self directoryIn: aWorkSession) fullName
]

{ #category : 'accessing' }
GtLAcpAdapter >> installName [
	^ packageName , '@' , version
]

{ #category : 'accessing' }
GtLAcpAdapter >> installedVersionUnder: aDirectory [
	| aFile |
	aFile := (aDirectory / 'node_modules' resolveString: packageName)
			/ 'package.json'.
	aFile exists ifFalse: [ ^ nil ].
	^ (STONJSON fromString: aFile contents) at: 'version' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLAcpAdapter >> isInstalledIn: aWorkSession [
	"The marker is written last, after the version and the executable were verified: a directory without it is a partial install."

	^ ((self directoryIn: aWorkSession) / self markerName) exists
]

{ #category : 'accessing' }
GtLAcpAdapter >> lockFileIn: aWorkSession [
	| aDirectory |
	aDirectory := self directoryIn: aWorkSession.
	^ aDirectory parent / (aDirectory basename , '.lock')
]

{ #category : 'accessing' }
GtLAcpAdapter >> markerName [
	^ '.gtl-complete'
]

{ #category : 'accessing' }
GtLAcpAdapter >> packageName [
	^ packageName
]

{ #category : 'accessing' }
GtLAcpAdapter >> partialDirectoryIn: aWorkSession [
	| aDirectory |
	aDirectory := self directoryIn: aWorkSession.
	^ aDirectory parent / (aDirectory basename , '.partial')
]

{ #category : 'printing' }
GtLAcpAdapter >> printOn: aStream [
	aStream
		nextPutAll: packageName;
		nextPut: $@;
		nextPutAll: version
]

{ #category : 'provisioning' }
GtLAcpAdapter >> provisionIn: aWorkSession step: aStep [
	"Single flight per version: one owner installs, the others wait for the lock to go and check the marker again; the lock of a dead install is taken over."

	(self isInstalledIn: aWorkSession)
		ifTrue: [ aStep message: 'shared install ' , (self directoryIn: aWorkSession) fullName.
			^ version ].
	(self directoryIn: aWorkSession) parent ensureCreateDirectory.
	((GtLSingleFlight
		lock: (GtLOwnedLock on: (self lockFileIn: aWorkSession))
		in: aWorkSession workbench
		subject: 'install of ' , self installName)
		run: [ self installIn: aWorkSession step: aStep ]
		unless: [ self isInstalledIn: aWorkSession ]
		step: aStep
		timeout: aWorkSession workbench settings adapterInstallTimeout)
		ifFalse: [ aStep message: 'installed by another operation' ].
	^ version
]

{ #category : 'initialization' }
GtLAcpAdapter >> setPackageName: aPackageName version: aVersion [
	packageName := aPackageName.
	version := aVersion
]

{ #category : 'accessing' }
GtLAcpAdapter >> version [
	^ version
]
