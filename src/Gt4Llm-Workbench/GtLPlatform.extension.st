Extension { #name : 'GtLPlatform' }

{ #category : '*Gt4Llm-Workbench' }
GtLPlatform >> accountHomePath [
	"The home of the account the VM runs as, from the platform's account database, or nil when the platform has none: the image's home stands in."

	^ nil
]

{ #category : '*Gt4Llm-Workbench' }
GtLPlatform >> claudeTrustKeyFor: aDirectory [
	"The key of a folder's project entry in Claude's trust file."

	^ aDirectory fullName
]

{ #category : '*Gt4Llm-Workbench' }
GtLPlatform >> defaultTerminalApplication [
	"The terminal a launch opens when its spec names none."

	^ self subclassResponsibility
]

{ #category : '*Gt4Llm-Workbench' }
GtLPlatform >> installerTarget [
	"The target part of the name of the GT installer of a local build: gt-installer-<this>."

	^ self subclassResponsibility
]

{ #category : '*Gt4Llm-Workbench' }
GtLPlatform >> privateDirectoryName [
	"The name of the folder of files with secret values in the temporary folder, one per account."

	^ self subclassResponsibility
]

{ #category : '*Gt4Llm-Workbench' }
GtLPlatform >> releasePlatformName [
	"The platform part of the name of a GT release asset: GlamorousToolkit-<this>-<tag>.zip."

	^ self subclassResponsibility
]

{ #category : '*Gt4Llm-Workbench' }
GtLPlatform >> shell [
	"The language of the scripts, environment files and hook commands the workbench writes for agents (GtLShellDialect)."

	^ self subclassResponsibility
]
