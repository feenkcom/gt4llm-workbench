"
I test the links a copy of an installation makes into its source, and how they keep the source from being deleted or refreshed.

A copy links shared parts (such as the package cache) instead of copying them ({{gtClass:GtLLinkMaker}}). The examples make copies on a temporary disk folder, where the real `ln` and `realpath` make and resolve the links, and delete it at the end. They cover:
- a link points at the resolved real target, never at another work session's link, and a work session another links into refuses Delete and Refresh image ({{gtMethod:GtLWorkbenchLinkExamples>>#linkedCopyOfALinkedCopyPointsAtTheRealTargetAndGuardsItsSource}})
- a copy is judged by the links it made: one whose Create still runs keeps its source taken, one that failed before it linked leaves it free ({{gtMethod:GtLWorkbenchLinkExamples>>#aCopyBeingCreatedKeepsItsSourceTaken}})
- a copy of a GT release, which has no package cache, links nothing, so its source can still be refreshed and deleted ({{gtMethod:GtLCopyInstallationImageSource>>#linksInto:for:}})
"
Class {
	#name : 'GtLWorkbenchLinkExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Image',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Image'
}

{ #category : 'examples' }
GtLWorkbenchLinkExamples >> aCopyBeingCreatedKeepsItsSourceTaken [
	"While the Create of a copy runs it may have made no link yet, but the links its plan names may come: the work session it copies counts it as linking into its image, so a Delete or Refresh of that session is not admitted meanwhile. Here a pre-copy hook of the Create asks, before any link is made."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.10 a copy whose Create runs keeps the work session it copies from being deleted or refreshed, before it made a link'>
	| theCopies aDirectory aWorkbench aSource aFirst aRequest aCreate theFacts |
	theCopies := GtLWorkbenchAgentImageSourceExamples new.
	aDirectory := (FileLocator temp / ('gtl-links-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	[ aWorkbench := theCopies diskWorkbenchIn: aDirectory.
	aSource := theCopies
			sourceInstallationAt: (aDirectory / 'gt-dev') ensureCreateDirectory.
	aFirst := (aWorkbench
			create: (theCopies copyRequestIn: aWorkbench from: aSource)) workSession.
	self assert: aFirst shutdown isDone.
	aRequest := theCopies
			copyRequestIn: aWorkbench
			from: aFirst installation directory.
	aRequest draftSpec imageSource
		addPreCopyHook: (GtLBlockPreCopyHook
				label: 'Ask the source who links into it'
				source: '[ :aSourceDirectory :aStep | aStep message: ((aStep target workSession workbench workSessions detect: [ :each | each installation notNil and: [ each installation directory = aSourceDirectory ] ]) workSessionsLinkingInto: aSourceDirectory) size printString , '' linking'' ]').
	aCreate := aWorkbench create: aRequest.
	theFacts := OrderedCollection new.
	theFacts
		add: aCreate isDone;
		add: aCreate workSession spec imageSource plan hasLinks;
		add: (aCreate steps
				detect: [ :each | each label = 'Ask the source who links into it' ]) message;
		add: aCreate workSession shutdown isDone;
		add: aCreate workSession delete isDone;
		add: aFirst delete isDone ]
		ensure: [ GtLSafeDeletion new deleteTree: aDirectory ].
	self assert: theFacts asArray equals: #(true true '1 linking' true true true).
	^ theFacts
]

{ #category : 'examples' }
GtLWorkbenchLinkExamples >> aCopyThatFailedBeforeItLinkedLeavesItsSourceFree [
	"A copy is judged by the links it made once no operation of it runs: one whose Copy files failed made none (here its source was not whole: its marker said in progress), so the work session it copies is deleted while the failed copy stays."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.10 a copy that failed or was cancelled before it linked does not keep the work session it copies from being deleted or refreshed'>
	| theCopies aDirectory aWorkbench aSource aFirst aCreate theFacts |
	theCopies := GtLWorkbenchAgentImageSourceExamples new.
	aDirectory := (FileLocator temp / ('gtl-links-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	[ aWorkbench := theCopies diskWorkbenchIn: aDirectory.
	aSource := theCopies
			sourceInstallationAt: (aDirectory / 'gt-dev') ensureCreateDirectory.
	aFirst := (aWorkbench
			create: (theCopies copyRequestIn: aWorkbench from: aSource)) workSession.
	self assert: aFirst shutdown isDone.
	(GtLFolderMarker
		inProgress: 'copyInstallation.copyEntries'
		operation: 'a cut copy')
		writeIn: aFirst installation directory
		on: aWorkbench environment host.
	aCreate := aWorkbench
			create: (theCopies copyRequestIn: aWorkbench from: aFirst installation directory).
	theFacts := OrderedCollection new.
	theFacts
		add: aCreate isFailed;
		add: (aCreate failedStep label beginsWith: 'Copy files');
		add: aCreate workSession spec imageSource plan hasLinks;
		add: (aFirst workSessionsLinkingInto: aFirst installation directory) isEmpty;
		add: aFirst delete isDone;
		add: aCreate workSession delete isDone ]
		ensure: [ GtLSafeDeletion new deleteTree: aDirectory ].
	self assert: theFacts asArray equals: #(true true true true true true).
	^ theFacts
]

{ #category : 'examples' }
GtLWorkbenchLinkExamples >> copyOfACopyWithoutPackageCacheLeavesItsSourceFree [
	"A GT release has no package cache: a copy of a work session made from one links nothing, although the plan names the package cache as linked."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.10 a work session is judged by the links another one made into it: a copy of a session whose installation has no package cache links nothing, and that session is refreshed and deleted while the copy exists'>
	| theCopies aDirectory aWorkbench aSource aFirst aSecond theFacts |
	theCopies := GtLWorkbenchAgentImageSourceExamples new.
	aDirectory := (FileLocator temp / ('gtl-links-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	[ aWorkbench := theCopies diskWorkbenchIn: aDirectory.
	aSource := theCopies
			sourceInstallationAt: (aDirectory / 'gt-release') ensureCreateDirectory.
	GtLSafeDeletion new deleteTree: aSource / 'pharo-local' / 'package-cache'.
	aFirst := (aWorkbench
			create: (theCopies copyRequestIn: aWorkbench from: aSource)) workSession.
	self assert: aFirst shutdown isDone.
	aSecond := (aWorkbench
			create: (theCopies copyRequestIn: aWorkbench from: aFirst installation directory))
			workSession.
	self assert: aSecond shutdown isDone.
	theFacts := OrderedCollection new.
	theFacts
		add: aSecond spec imageSource plan hasLinks;
		add: (aSecond installation directory / 'pharo-local' / 'package-cache') exists not;
		add: (aFirst workSessionsLinkingInto: aFirst installation directory) isEmpty;
		add: aFirst refreshImage isDone;
		add: aFirst delete isDone;
		add: aSecond delete isDone ]
		ensure: [ GtLSafeDeletion new deleteTree: aDirectory ].
	self assert: theFacts asArray equals: #(true true true true true true).
	^ theFacts
]

{ #category : 'examples' }
GtLWorkbenchLinkExamples >> linkedCopyOfALinkedCopyPointsAtTheRealTargetAndGuardsItsSource [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.4 agent-workbench/client-3.10 agent-workbench/client-3.3 links are symbolic links, which a user without administrator rights makes; they point at resolved real targets, never at a link; Delete and Refresh of a work session refuse while another work session links into its folder'>
	| theCopies aDirectory aWorkbench aSource aFirst aSecond aLink theFacts |
	theCopies := GtLWorkbenchAgentImageSourceExamples new.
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
		add: (GtLHost current processes
				runShort: (GtLCommand executable: '/usr/bin/readlink' arguments: {aLink fullName}))
				output trimBoth
				= (GtLHost current files realPathOf: aSource / 'pharo-local' / 'package-cache')
						fullName;
		add: (aFirst delete reason includesSubstring: 'links into this folder');
		add: (aFirst refreshImage reason
				includesSubstring: 'links into this image');
		add: (aFirst installation isCompleteOn: GtLHost macOS);
		add: aSecond delete isDone;
		add: aFirst delete isDone;
		add: (aSource / 'pharo-local' / 'package-cache' / 'Shared-1.mcz') exists ]
		ensure: [ GtLSafeDeletion new deleteTree: aDirectory ].
	self
		assert: theFacts asArray
		equals: #(true true true true true true true true).
	^ theFacts
]
