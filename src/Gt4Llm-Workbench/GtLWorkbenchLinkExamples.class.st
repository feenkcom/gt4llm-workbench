"
I am the examples of the links between work sessions on a disk temp folder with the real ln and realpath: a link points at the real target, never at another work session's link, and a work session that another one links into is neither deleted nor refreshed under it.
"
Class {
	#name : 'GtLWorkbenchLinkExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchLinkExamples >> linkedCopyOfALinkedCopyPointsAtTheRealTargetAndGuardsItsSource [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.4 agent-workbench/client-3.10 agent-workbench/client-3.3 links are symbolic links, which a user without administrator rights makes; they point at resolved real targets, never at a link; Delete and Refresh of a work session refuse while another work session links into its folder'>
	| theCopies aDirectory aWorkbench aSource aFirst aSecond aLink theFacts |
	theCopies := GtLWorkbenchImageSourceExamples new.
	aDirectory := (FileLocator temp / ('gtl-links-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	[ aWorkbench := theCopies diskWorkbenchIn: aDirectory.
	aSource := theCopies
			sourceInstallationAt: (aDirectory / 'gt-dev') ensureCreateDirectory.
	aFirst := (aWorkbench
			create: (theCopies copyRequestIn: aWorkbench from: aSource)) workSession.
	self assert: aFirst shutdown isDone.
	self
		assert: (aFirst installation directory / 'pharo-local' / 'package-cache') isSymlink.
	aSecond := (aWorkbench
			create: (theCopies copyRequestIn: aWorkbench from: aFirst installation directory))
			workSession.
	self assert: aSecond shutdown isDone.
	aLink := aSecond installation directory / 'pharo-local' / 'package-cache'.
	theFacts := OrderedCollection new.
	theFacts
		add: aLink isSymlink;
		add: (GtLProcessRunner new
				runShort: (GtLCommand executable: '/usr/bin/readlink' arguments: {aLink fullName}))
				output trimBoth
				= (GtLProcessRunner new realPathOf: aSource / 'pharo-local' / 'package-cache')
						fullName;
		add: (aFirst delete failure messageText includesSubstring: 'links into this folder');
		add: (aFirst refreshImage failure messageText
				includesSubstring: 'links into this image');
		add: aFirst installation isComplete;
		add: aSecond delete isDone;
		add: aFirst delete isDone;
		add: (aSource / 'pharo-local' / 'package-cache' / 'Shared-1.mcz') exists ]
		ensure: [ GtLSafeDeletion new deleteTree: aDirectory ].
	self
		assert: theFacts asArray
		equals: #(true true true true true true true true).
	^ theFacts
]
