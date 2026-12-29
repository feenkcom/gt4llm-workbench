"
I am the ACP adapter that an ACP launch runs: an npm package at a pinned version.

I am claude-agent-acp for Claude Code ({{gtMethod:GtLAcpAdapter class>>#claudeAgentAcp}}) or codex-acp for Codex ({{gtMethod:GtLAcpAdapter class>>#codexAcp}}).

I am installed once per version for all work sessions of a workbench, under `downloads/acp/<package>@<version>` of its root; nothing of me is in an agent folder. {{gtMethod:GtLAcpAdapter>>#provisionIn:step:}} installs me as a make-once: one operation installs under a lock file, the others wait and check again, and the lock of an install that died is taken over. npm writes into a .partial directory, which gets its completion marker last and is then renamed into place, so a partial install is never taken for an installed one. The install times out after the workbench setting adapterInstallTimeout.

The agent kind names its pin ({{gtMethod:GtLAgentKind>>#acpAdapter}}), and a work session keeps the version of its first launch ({{gtMethod:GtLAcpRunMode>>#adapterFor:}}). I am not {{gtClass:GtLACPAdapter}} of Gt4Llm-ACP, which describes how the agent image starts an adapter.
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

{ #category : 'installing' }
GtLAcpAdapter >> installIn: aWorkSession step: aContext [
	"npm installs into a partial directory; it is verified, gets its marker last and is renamed into place."

	| aPartial |
	aPartial := self partialDirectoryIn: aWorkSession.
	aContext host
		deleteTree: aPartial;
		ensureFolder: aPartial;
		deleteTree: (self directoryIn: aWorkSession).
	aContext message: 'npm install ' , self installName.
	aContext
		runLongOrFail: (self installCommandInto: aPartial)
		exitCodeFile: aPartial / 'install.exit'
		timeout: aWorkSession workbench settings adapterInstallTimeout
		failure: 'npm install of ' , self installName , ' failed (see '
				, (aPartial / 'install.log') fullName , ')'.
	((self installedVersionUnder: aPartial) = version
		and: [ (self executableUnder: aPartial) exists ])
		ifFalse: [ self error: 'npm did not install ' , self installName ].
	aContext host
		write: version to: aPartial / self markerName;
		rename: aPartial to: (self directoryIn: aWorkSession).
	aContext message: 'installed ' , (self directoryIn: aWorkSession) fullName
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
	^ (GtLCanonicalJson readFile: aFile) at: 'version' ifAbsent: [ nil ]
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
GtLAcpAdapter >> provisionIn: aWorkSession step: aContext [
	"Make-once per version: one owner installs, the others wait for the lock to go and check the marker again; the lock of a dead install is taken over."

	(self isInstalledIn: aWorkSession)
		ifTrue: [ aContext
				message: 'shared install ' , (self directoryIn: aWorkSession) fullName.
			^ version ].
	aContext host ensureFolder: (self directoryIn: aWorkSession) parent.
	((GtLMakeOnce
		lock: (GtLLockFile on: (self lockFileIn: aWorkSession))
		host: aContext host
		subject: 'install of ' , self installName)
		run: [ self installIn: aWorkSession step: aContext ]
		unless: [ self isInstalledIn: aWorkSession ]
		step: aContext
		timeout: aWorkSession workbench settings adapterInstallTimeout)
		ifFalse: [ aContext message: 'installed by another operation' ].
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
