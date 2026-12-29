"
I am the step of a copy of an installation that copies the entries the copy plan marks copied into the installation folder; the installation to copy is only read.

I am a {{gtClass:GtLCopyTreeAction}} of Gt4Llm-Operations-Images, which gives me the folder marker that says whether the copy is in progress or complete ({{gtClass:GtLFolderMarker}}), its check, and a clone where the volume can, a plain copy otherwise. My entries are the output of the plan step ({{gtClass:GtLPlanCopyAction}}); I copy only those marked copied ({{gtMethod:GtLCopyEntriesAction>>#entryPathsIn:}}), and the next step links the others ({{gtClass:GtLLinkSharedEntriesAction}}). My timeout is the image source's.

Like the unpack of a release ({{gtClass:GtLUnpackReleaseAction}}), I have no undo of my own: in a Refresh or Update my folder is `image.new`, which the provisioning's undo removes ({{gtClass:GtLRemoveImageNewAction}}); in a Create, a copy cut here leaves an incomplete work session that Retry or Delete repairs. My persisted type is copyInstallation.copyEntries.
"
Class {
	#name : 'GtLCopyEntriesAction',
	#superclass : 'GtLCopyTreeAction',
	#traits : 'TGtLImageSourceStep',
	#classTraits : 'TGtLImageSourceStep classTrait - {#label:imageSource:}',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLCopyEntriesAction class >> jsonType [
	^ 'copyInstallation.copyEntries'
]

{ #category : 'instance creation' }
GtLCopyEntriesAction class >> label: aLabel imageSource: anImageSource entries: anOutputReference [
	^ self
		with: (Dictionary new
				at: 'label' put: aLabel;
				at: 'imageSource' put: anImageSource asSpecDictionary;
				at: 'entries' put: anOutputReference;
				yourself)
]

{ #category : 'declaring' }
GtLCopyEntriesAction class >> parameters [
	^ {GtLActionParameter named: #label kind: #string.
		GtLActionParameter named: #imageSource kind: #json.
		GtLActionParameter named: #entries kind: #json}
]

{ #category : 'running' }
GtLCopyEntriesAction >> copyTimeoutIn: aContext [
	^ self imageSource timeout
]

{ #category : 'running' }
GtLCopyEntriesAction >> entryPathsIn: aContext [
	"The entries the copy plan's step copies (its output entries), not the ones it links."

	^ (self imageSource
		entriesOf: (self valueOf: #entries in: aContext)
		for: (self workSessionIn: aContext))
		select: [ :each | each isCopied ]
		thenCollect: [ :each | each relativePath ]
]

{ #category : 'running' }
GtLCopyEntriesAction >> exitFileIn: aContext [
	^ (self workSessionIn: aContext) directory / 'logs' / 'copy.exit'
]

{ #category : 'running' }
GtLCopyEntriesAction >> folderIn: aContext [
	^ ((self workSessionIn: aContext) installationIn: aContext) directory
]

{ #category : 'accessing' }
GtLCopyEntriesAction >> folderLocation [
	"I have no target parameter: my folder is the installation my step provisions (folderIn:)."

	^ self shouldNotImplement
]

{ #category : 'accessing' }
GtLCopyEntriesAction >> intent [
	^ 'copies the copied entries into the installation folder; the source is only read'
]

{ #category : 'running' }
GtLCopyEntriesAction >> sourceIn: aContext [
	^ self imageSource sourceDirectoryFor: (self workSessionIn: aContext)
]

{ #category : 'accessing' }
GtLCopyEntriesAction >> sourceName [
	^ (self imageSource) path
]

{ #category : 'running' }
GtLCopyEntriesAction >> undoActionIn: aContext [
	"As the unpack of a release (GtLUnpackReleaseAction): in a Refresh the installation is image.new, which the provisioning's undo removes; in a Create, Retry or Delete repairs."

	^ nil
]
