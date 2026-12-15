"
I simulate gt-installer local-build: I print its stage lines (as seen live), start a child (the build VM) and, when I build, leave an installation with gtoolkit.yaml and cloned repositories in the --workspace folder. Behaviours: #builds, #fails (exit 1 while building), #hangs (keeps building until stopped).
"
Class {
	#name : 'GtLFakeInstallerProgram',
	#superclass : 'GtLFakeProgram',
	#instVars : [
		'behavior'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'instance creation' }
GtLFakeInstallerProgram class >> behavior: aSymbol [
	^ self new behavior: aSymbol
]

{ #category : 'accessing' }
GtLFakeInstallerProgram >> behavior: aSymbol [
	"#builds, #fails or #hangs"

	behavior := aSymbol
]

{ #category : 'running' }
GtLFakeInstallerProgram >> buildIn: aWorkspace [
	GtLFakeProcessRunner createInstallationIn: aWorkspace.
	aWorkspace / 'gtoolkit.yaml'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '---';
				lf;
				nextPutAll: 'image_version:';
				lf;
				nextPutAll: '  major: 1';
				lf;
				nextPutAll: '  minor: 1';
				lf;
				nextPutAll: '  patch: 725';
				lf;
				nextPutAll: 'image_name: GlamorousToolkit';
				lf ]
]

{ #category : 'running' }
GtLFakeInstallerProgram >> cloneRepositoriesIn: aWorkspace [
	#('feenkcom/gtoolkit' 'feenkcom/gt4llm' 'feenkcom/lepiter')
		do: [ :aName | 
			| aGitDirectory |
			aGitDirectory := (aWorkspace / 'pharo-local' / 'iceberg' resolveString: aName)
					/ '.git'.
			(aGitDirectory / 'refs' / 'heads') ensureCreateDirectory.
			aGitDirectory / 'HEAD'
				writeStreamDo: [ :aStream | 
					aStream
						nextPutAll: 'ref: refs/heads/main';
						lf ].
			aGitDirectory / 'refs' / 'heads' / 'main'
				writeStreamDo: [ :aStream | 
					aStream
						nextPutAll: '265cc59a5f4a9684d57829696917fb00f124cc12';
						lf ] ]
]

{ #category : 'testing' }
GtLFakeInstallerProgram >> handles: aCommand [
	^ (aCommand executable asFileReference basename beginsWith: 'gt-installer')
		and: [ aCommand arguments includes: 'local-build' ]
]

{ #category : 'running' }
GtLFakeInstallerProgram >> print: theLines to: aCommand [
	aCommand logFile parent ensureCreateDirectory.
	aCommand logFile
		ensureDelete;
		writeStreamDo: [ :aStream | 
			theLines
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ]
]

{ #category : 'accessing' }
GtLFakeInstallerProgram >> stagesAfterBuilding [
	^ #('✨  Done in 8 minutes' '📝 Setting up for local build...' 'To start GlamorousToolkit run:' '  cd "glamoroustoolkit"' '  GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit')
]

{ #category : 'output' }
GtLFakeInstallerProgram >> stagesAfterBuildingFor: aCommand [
	| theStages |
	theStages := OrderedCollection withAll: self stagesAfterBuilding.
	(aCommand arguments includes: '--no-gt-world')
		ifFalse: [ theStages add: '🔨 Setting up GtWorld...' afterIndex: 2 ].
	^ theStages asArray
]

{ #category : 'accessing' }
GtLFakeInstallerProgram >> stagesUntilBuilding [
	^ #('🔍 Checking the system...' '📥 Downloading files...' '📦 Extracting files...' '🚚 Moving files...' '📝 Creating build scripts...' '🔨 Preparing the image...' '🔨 Building Glamorous Toolkit...')
]

{ #category : 'running' }
GtLFakeInstallerProgram >> start: aCommand exitCodeFile: anExitFile in: aFakeRunner [
	"As the real installer, the seed image and the VM are in the workspace after the first stages (Extracting / Moving files), long before the build ends."

	| aProcess aWorkspace |
	aProcess := aFakeRunner newProcess: #long command: aCommand.
	aFakeRunner newChildOf: aProcess kind: #buildVm.
	aWorkspace := self
			fileAt: (aCommand arguments after: '--workspace')
			like: anExitFile.
	aWorkspace ensureCreateDirectory.
	GtLFakeProcessRunner createInstallationIn: aWorkspace.
	self cloneRepositoriesIn: aWorkspace.
	behavior = #hangs
		ifTrue: [ self print: self stagesUntilBuilding to: aCommand.
			^ aProcess identity ].
	behavior = #fails
		ifTrue: [ self
				print: self stagesUntilBuilding , #('Error: the build VM exited with code 1')
				to: aCommand.
			self exit: 1 file: anExitFile ]
		ifFalse: [ self buildIn: aWorkspace.
			self
				print: self stagesUntilBuilding , (self stagesAfterBuildingFor: aCommand)
				to: aCommand.
			self exit: 0 file: anExitFile ].
	aFakeRunner endProcess: aProcess.
	^ aProcess identity
]
