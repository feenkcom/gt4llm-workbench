Extension { #name : 'GtLHost' }

{ #category : '*Gt4Llm-Workbench' }
GtLHost >> defaultTerminalApplication [
	"The terminal a launch opens when its profile names none: the terminal application of the host's default terminal type."

	| aType |
	self refuseUnless: #terminalLaunch.
	aType := self terminals defaultTerminalType
			ifNil: [ ^ self
					error: 'the workbench has no default terminal on ' , self systemName
							, ': give the profile a terminal application' ].
	^ (GtLTerminalApplication allSubclasses
		detect: [ :each | each isAbstract not and: [ each jsonType = aType ] ]) new
]

{ #category : '*Gt4Llm-Workbench' }
GtLHost class >> workbenchCapabilityLabels [
	"The capabilities of the workbench's own intents (GtLHost class>>#capabilityLabels)."

	<gtlHostCapabilities>
	^ Dictionary new
		at: #terminalRunMode put: 'the terminal scripts and a terminal';
		yourself
]

{ #category : '*Gt4Llm-Workbench' }
GtLHost class >> workbenchIntents [
	"The intents of the workbench's own actions (GtLHost class>>#intents)."

	<gtlHostIntents>
	^ Dictionary new
		at: #enableWorkbench put: 'Enabling the workbench' -> #atomicFiles;
		at: #localBuild put: 'Building an image locally' -> #releaseImages;
		at: #copyWithLinks
			put: 'Copying an installation with links' -> #copyWithLinks;
		at: #refreshImage put: 'Refreshing an agent image' -> #copyWithLinks;
		at: #deleteSession put: 'Deleting a work session' -> #imageProcesses;
		at: #terminalLaunch
			put: 'Launching an agent in a terminal' -> #terminalRunMode;
		yourself
]
