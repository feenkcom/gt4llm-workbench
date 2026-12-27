"
I am the fake `/bin/cp -R` of the workbench examples, also with `-c` (an APFS clone).

I copy as cp does on the example's file system: into an existing folder each source goes under its own name, else the one source becomes the target; a link is copied as a link and a file keeps its mode ({{gtMethod:GtLFakeCopyProgram>>#copy:to:}}). `-c` copies where the volume cannot clone, so it never fails for that. I am one of the default programs of {{gtClass:GtLFakeWorkbenchProcesses}} ({{gtMethod:GtLFakeWorkbenchProcesses>>#programs}}), so every copy of an installation or a folder in a workbench example goes through me, mostly in {{gtClass:GtLWorkbenchAgentImageSourceExamples}}.
"
Class {
	#name : 'GtLFakeCopyProgram',
	#superclass : 'GtLFakeProgram',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'running' }
GtLFakeCopyProgram >> copy: aSource to: aTarget [
	"As cp -R: a link is copied as a link, a file keeps its mode."

	aSource isSymlink
		ifTrue: [ aTarget parent ensureCreateDirectory.
			^ aSource fileSystem store gtlCopyLink: aSource path to: aTarget path ].
	aSource isDirectory
		ifFalse: [ aTarget parent ensureCreateDirectory.
			aSource copyTo: aTarget.
			^ aTarget fileSystem store
				gtlCopyPermissionsFrom: aSource path
				to: aTarget path ].
	aTarget ensureCreateDirectory.
	aSource children do: [ :each | self copy: each to: aTarget / each basename ]
]

{ #category : 'testing' }
GtLFakeCopyProgram >> handles: aCommand [
	^ aCommand executable = '/bin/cp'
]

{ #category : 'running' }
GtLFakeCopyProgram >> start: aCommand exitCodeFile: anExitFile in: aFakeProcessService [
	"cp [-c] -R <sources> <target>, as GtLFakeHost>>#playClone: plays it: into an existing folder each source goes under its own name, else the one source becomes the target. cp -c copies where the volume cannot clone, so it never fails for that."

	| aProcess theArguments theSources aTarget |
	aProcess := aFakeProcessService newProcess: #long command: aCommand.
	theArguments := aCommand arguments.
	theSources := (theArguments allButFirst: (theArguments indexOf: '-R'))
			allButLast collect: [ :each | self fileAt: each like: anExitFile ].
	aTarget := self fileAt: theArguments last like: anExitFile.
	aTarget isDirectory
		ifTrue: [ theSources do: [ :each | self copy: each to: aTarget / each basename ] ]
		ifFalse: [ self copy: theSources first to: aTarget ].
	self exit: 0 file: anExitFile.
	aFakeProcessService endProcess: aProcess.
	^ aProcess identity
]
