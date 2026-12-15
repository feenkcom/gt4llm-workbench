Extension { #name : 'GtLPosixPlatform' }

{ #category : '*Gt4Llm-Workbench' }
GtLPosixPlatform >> accountHomePath [
	^ GtLUserAccount homeDirectoryPath
]

{ #category : '*Gt4Llm-Workbench' }
GtLPosixPlatform >> architecture [
	"aarch64 or x86_64, as the VM names the processor."

	^ architecture
		ifNil: [ (#('aarch64' 'arm64') includes: (Smalltalk vm getSystemAttribute: 1003))
				ifTrue: [ 'aarch64' ]
				ifFalse: [ 'x86_64' ] ]
]

{ #category : '*Gt4Llm-Workbench' }
GtLPosixPlatform >> defaultTerminalApplication [
	^ self defaultTerminalApplicationOn: self systemName
]

{ #category : '*Gt4Llm-Workbench' }
GtLPosixPlatform >> defaultTerminalApplicationOn: aSystemName [
	"Terminal.app on macOS; the workbench has no terminal of its own for another system, so a profile there names one."

	aSystemName = 'MacOS' ifTrue: [ ^ GtLMacTerminalApplication new ].
	^ self
		error: 'the workbench has no default terminal on ' , aSystemName
				, ': give the profile a terminal application'
]

{ #category : '*Gt4Llm-Workbench' }
GtLPosixPlatform >> installerTarget [
	^ self installerTargetOf: self systemName architecture: self architecture
]

{ #category : '*Gt4Llm-Workbench' }
GtLPosixPlatform >> installerTargetOf: aSystemName architecture: anArchitecture [
	^ anArchitecture
		, (aSystemName = 'MacOS'
				ifTrue: [ '-apple-darwin' ]
				ifFalse: [ '-unknown-linux-gnu' ])
]

{ #category : '*Gt4Llm-Workbench' }
GtLPosixPlatform >> privateDirectoryName [
	^ 'gtl-workbench-' , (Smalltalk os environment at: 'USER' ifAbsent: [ 'user' ])
]

{ #category : '*Gt4Llm-Workbench' }
GtLPosixPlatform >> releasePlatformName [
	^ self releasePlatformNameOf: self systemName architecture: self architecture
]

{ #category : '*Gt4Llm-Workbench' }
GtLPosixPlatform >> releasePlatformNameOf: aSystemName architecture: anArchitecture [
	^ aSystemName , '-' , anArchitecture
]

{ #category : '*Gt4Llm-Workbench' }
GtLPosixPlatform >> setSystem: aSystemName architecture: anArchitecture [
	systemName := aSystemName.
	architecture := anArchitecture
]

{ #category : '*Gt4Llm-Workbench' }
GtLPosixPlatform >> shell [
	^ GtLPosixShell new
]

{ #category : '*Gt4Llm-Workbench' }
GtLPosixPlatform class >> system: aSystemName architecture: anArchitecture [
	"A POSIX platform that says it runs on aSystemName (MacOS or Linux) with anArchitecture, whatever the VM runs on: the examples' environment, so that they name the same downloads and terminal on every system."

	^ self new setSystem: aSystemName architecture: anArchitecture
]

{ #category : '*Gt4Llm-Workbench' }
GtLPosixPlatform >> systemName [
	"MacOS, else Linux: the POSIX systems GT ships for."

	^ systemName
		ifNil: [ Smalltalk os isMacOS ifTrue: [ 'MacOS' ] ifFalse: [ 'Linux' ] ]
]
