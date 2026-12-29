"
I am the step of a release image source that unpacks the downloaded release into the installation folder.

I am a {{gtClass:GtLUnpackAction}} of Gt4Llm-Operations-Images, which gives me the folder marker, its check, the unpack as a long command, and the host intent #unpackArchive. The image source gives my archive (the release's zip in the release cache), my folder (the installation my step provisions) and my exit file (logs/unpack.exit of the session folder).

I have no undo of my own ({{gtMethod:GtLUnpackReleaseAction>>#undoActionIn:}}). In a Refresh image or Update image my folder is `image.new`, which the undo of the provisioning removes ({{gtClass:GtLRemoveImageNewAction}}); in a Create the folder step is a commit point before me, so a Create cut here leaves an incomplete work session that Retry or Delete repairs. My persisted type is release.unpack.
"
Class {
	#name : 'GtLUnpackReleaseAction',
	#superclass : 'GtLUnpackAction',
	#traits : 'TGtLImageSourceStep',
	#classTraits : 'TGtLImageSourceStep classTrait',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLUnpackReleaseAction class >> jsonType [
	^ 'release.unpack'
]

{ #category : 'running' }
GtLUnpackReleaseAction >> archiveIn: aContext [
	^ self imageSource cachedZipIn: (self workSessionIn: aContext) workbench
]

{ #category : 'running' }
GtLUnpackReleaseAction >> exitFileIn: aContext [
	^ (self workSessionIn: aContext) directory / 'logs' / 'unpack.exit'
]

{ #category : 'running' }
GtLUnpackReleaseAction >> folderIn: aContext [
	^ ((self workSessionIn: aContext) installationIn: aContext) directory
]

{ #category : 'accessing' }
GtLUnpackReleaseAction >> folderLocation [
	"I have no folder parameter: my folder is the installation my step provisions (folderIn:)."

	^ self shouldNotImplement
]

{ #category : 'accessing' }
GtLUnpackReleaseAction >> intent [
	^ 'unpacks the release into the installation folder, under a marker of its own'
]

{ #category : 'running' }
GtLUnpackReleaseAction >> undoActionIn: aContext [
	^ nil
]
