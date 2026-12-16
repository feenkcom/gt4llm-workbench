"
I am the examples of a copy made in chunks, where the file system cannot clone: it keeps what a clone keeps, the file modes (the VM stays executable) and the links inside the copied entries, copied as links.
"
Class {
	#name : 'GtLWorkbenchChunkedCopyExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchChunkedCopyExamples >> chunkedCopyKeepsModesAndLinks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.1 agent-workbench/client-3.2 a copy in chunks keeps the file modes and copies a link as a link; the image starts from the copied VM'>
	| aDirectory anExamples aWorkbench aSource aRequest anOperation anInstallation aCopyStep theFacts |
	aDirectory := (FileLocator temp / ('gtl-chunked-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	anExamples := GtLWorkbenchImageSourceExamples new.
	[ aWorkbench := anExamples diskWorkbenchIn: aDirectory.
	(aWorkbench environment processRunner
		programFor: (GtLCommand executable: '/bin/cp' arguments: #())) beWithoutClones.
	aSource := anExamples
			sourceInstallationAt: (aDirectory / 'gt-dev') ensureCreateDirectory.
	aSource fileSystem store
		gtlSymlink: 'Shared-1.mcz'
		at: (aSource / 'pharo-local' / 'package-cache' / 'Latest.mcz') fullName.
	aRequest := anExamples copyRequestIn: aWorkbench from: aSource.
	aRequest draftSpec imageSource plan: (GtLCopyPlan plainGt linked: #()).
	anOperation := aWorkbench create: aRequest.
	anInstallation := anOperation workSession installation.
	aCopyStep := anOperation steps
			detect: [ :each | each label beginsWith: 'Copy files' ].
	theFacts := {anOperation isDone.
			aCopyStep message includesSubstring: '0 cloned (APFS)'.
			anInstallation vmExecutable isSymlink.
			anInstallation vmExecutable permissions ownerExecute.
			(anInstallation directory / 'pharo-local' / 'package-cache' / 'Latest.mcz')
				isSymlink.
			(anInstallation directory / 'pharo-local' / 'package-cache' / 'Latest.mcz')
				contents}.
	anOperation isDone
		ifTrue: [ self assert: anOperation workSession shutdown isDone.
			self assert: anOperation workSession delete isDone ] ]
		ensure: [ GtLSafeDeletion new deleteTree: aDirectory ].
	self
		assert: theFacts
		equals: {true.
				true.
				false.
				true.
				true.
				'a shared package'}.
	^ anOperation
]
