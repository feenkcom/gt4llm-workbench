"
I simulate /bin/cp -R (and -c, an APFS clone) on the example's file system. When the file system cannot clone (clones = false), cp -c fails as on a volume without clonefile(2).
"
Class {
	#name : 'GtLFakeCopyProgram',
	#superclass : 'GtLFakeProgram',
	#instVars : [
		'clones'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'accessing' }
GtLFakeCopyProgram >> beWithoutClones [
	clones := false
]

{ #category : 'accessing' }
GtLFakeCopyProgram >> clones [
	^ clones ifNil: [ true ]
]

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
GtLFakeCopyProgram >> start: aCommand exitCodeFile: anExitFile in: aFakeRunner [
	"cp [-c] -R <source> <target>: the target is created with the source's contents."

	| aProcess aSource aTarget |
	aProcess := aFakeRunner newProcess: #long command: aCommand.
	((aCommand arguments includes: '-c') and: [ self clones not ])
		ifTrue: [ self exit: 1 file: anExitFile ]
		ifFalse: [ aSource := self
					fileAt: (aCommand arguments at: aCommand arguments size - 1)
					like: anExitFile.
			aTarget := self fileAt: aCommand arguments last like: anExitFile.
			self copy: aSource to: aTarget.
			self exit: 0 file: anExitFile ].
	aFakeRunner endProcess: aProcess.
	^ aProcess identity
]
