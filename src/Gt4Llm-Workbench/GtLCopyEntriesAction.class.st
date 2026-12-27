"
I am the step of a copy of an installation that copies the copied entries of the copy plan into the installation folder.

I am the copy of a folder tree of Gt4Llm-Operations-Images ({{gtClass:GtLCopyTreeAction}}: the folder marker, a file in the folder it creates that says whether the copy is in progress or complete ({{gtClass:GtLFolderMarker}}), its check, a clone where the volume can and a plain copy otherwise), on the installation to copy, which is only read. My entries are the output of the plan step ({{gtClass:GtLPlanCopyAction}}); I copy only those it marks copied ({{gtMethod:GtLCopyEntriesAction>>#entryPathsIn:}}), and the links are the next step's ({{gtClass:GtLLinkSharedEntriesAction}}). My timeout is the image source's.

As the unpack of a release ({{gtClass:GtLUnpackReleaseAction}}), I have no undo of my own: in a Refresh or Update my folder is `image.new`, which the provisioning's undo removes; in a Create, a copy cut here leaves an incomplete work session that Retry or Delete repairs. My persisted type is copyInstallation.copyEntries.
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
	^ {GtLParameter named: #label kind: #string.
		GtLParameter named: #imageSource kind: #json.
		GtLParameter named: #entries kind: #json}
]

{ #category : 'running' }
GtLCopyEntriesAction >> compensationIn: aStep [
	"As the unpack of a release (GtLUnpackReleaseAction): in a Refresh the installation is image.new, which the provisioning's undo removes; in a Create, Retry or Delete repairs."

	^ nil
]

{ #category : 'running' }
GtLCopyEntriesAction >> copyTimeoutIn: aStep [
	^ (self imageSource) timeout
]

{ #category : 'running' }
GtLCopyEntriesAction >> entryPathsIn: aStep [
	"The entries the copy plan's step copies (its output entries), not the ones it links."

	^ ((self imageSource)
		entriesOf: (self valueOf: #entries in: aStep)
		for: (self workSessionIn: aStep))
		select: [ :each | each isCopied ]
		thenCollect: [ :each | each relativePath ]
]

{ #category : 'running' }
GtLCopyEntriesAction >> exitFileIn: aStep [
	^ (self workSessionIn: aStep) directory / 'logs' / 'copy.exit'
]

{ #category : 'running' }
GtLCopyEntriesAction >> folderIn: aStep [
	^ ((self workSessionIn: aStep) installationIn: aStep) directory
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
GtLCopyEntriesAction >> sourceIn: aStep [
	^ (self imageSource) sourceDirectoryFor: (self workSessionIn: aStep)
]

{ #category : 'accessing' }
GtLCopyEntriesAction >> sourceName [
	^ (self imageSource) path
]
