"
I am the fake curl and wget of the workbench examples: a download writes a fake file, and its `.sha256` the checksum a release page publishes for it.

I play the commands the host's files service builds for a download (`curl -o <file> <url>`, `wget -O <file> <url>`) on the example's file system. {{gtMethod:GtLFakeDownloadProgram>>#checksumBehavior:}} decides how the checksum answers: published (the default), wrong, missing (curl --fail's exit code 22), or a cancel while the checksum or the file is fetched; {{gtMethod:GtLFakeDownloadProgram>>#urls}} remembers what was fetched. I am one of the default programs of {{gtClass:GtLFakeWorkbenchProcesses}}; examples reach me with {{gtMethod:GtLFakeWorkbenchProcesses>>#downloadProgram}}, mostly {{gtClass:GtLWorkbenchDownloadExamples}}, and also {{gtClass:GtLWorkbenchAgentImageSourceExamples}} and {{gtClass:GtLWorkbenchDeleteExamples}}.
"
Class {
	#name : 'GtLFakeDownloadProgram',
	#superclass : 'GtLFakeProgram',
	#instVars : [
		'urls',
		'checksumBehavior'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLFakeDownloadProgram >> checksumBehavior [
	^ checksumBehavior ifNil: [ #published ]
]

{ #category : 'accessing' }
GtLFakeDownloadProgram >> checksumBehavior: aSymbol [
	"#published, #wrong, #missing, #cancelled (while the checksum is fetched) or #cancelledInTheDownload (once a part of the file was written)"

	checksumBehavior := aSymbol
]

{ #category : 'running' }
GtLFakeDownloadProgram >> contentsAt: aUrl [
	| aDownloadUrl |
	(aUrl endsWith: '.sha256') ifFalse: [ ^ 'fake zip of ' , aUrl ].
	aDownloadUrl := aUrl allButLast: '.sha256' size.
	^ (self checksumBehavior = #wrong
		ifTrue: [ 'deadbeef' ]
		ifFalse: [ (SHA256 hashMessage: (self contentsAt: aDownloadUrl) asByteArray) hex ])
		, '  ' , (aDownloadUrl copyAfterLast: $/)
]

{ #category : 'testing' }
GtLFakeDownloadProgram >> handles: aCommand [
	^ #('/usr/bin/curl' '/usr/bin/wget') includes: aCommand executable
]

{ #category : 'running' }
GtLFakeDownloadProgram >> start: aCommand exitCodeFile: anExitFile in: aFakeProcessService [
	"curl ... -o <file> <url> or wget -q -O <file> <url>."

	| aProcess theArguments aUrl aFile isChecksum |
	aProcess := aFakeProcessService newProcess: #long command: aCommand.
	theArguments := aCommand arguments.
	aUrl := theArguments last.
	aFile := self
			fileAt: (theArguments
					at: ((theArguments indexOf: '-o') max: (theArguments indexOf: '-O')) + 1)
			like: anExitFile.
	self urls add: aUrl.
	isChecksum := aUrl endsWith: '.sha256'.
	(isChecksum and: [ self checksumBehavior = #cancelled ])
		ifTrue: [ aFakeProcessService endProcess: aProcess.
			GtLOperationCancelled signal: 'cancelled while downloading ' , aUrl ].
	(isChecksum not and: [ self checksumBehavior = #cancelledInTheDownload ])
		ifTrue: [ aFile parent ensureCreateDirectory.
			aFile writeStreamDo: [ :aStream | aStream nextPutAll: 'a part of ' , aUrl ].
			aFakeProcessService endProcess: aProcess.
			GtLOperationCancelled signal: 'cancelled while downloading ' , aUrl ].
	(isChecksum and: [ self checksumBehavior = #missing ])
		ifTrue: [ self exit: 22 file: anExitFile ]
		ifFalse: [ aFile parent ensureCreateDirectory.
			aFile
				ensureDelete;
				writeStreamDo: [ :aStream | aStream nextPutAll: (self contentsAt: aUrl) ].
			self exit: 0 file: anExitFile ].
	aFakeProcessService endProcess: aProcess.
	^ aProcess identity
]

{ #category : 'accessing' }
GtLFakeDownloadProgram >> urls [
	^ urls ifNil: [ urls := OrderedCollection new ]
]
