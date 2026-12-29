"
I am the image controller of the example launcher: the image of one installation folder, a process of my environment's host.

I say only where the image runs from and how I keep its process: the command (the VM where the release layout of my host puts it, on the installation's image, which stays up with --no-quit), the installation lock (launcher.lock in the folder, {{gtClass:GtLInstallationLock}}) whose owner is the folder, and the identity I note at the spawn and forget at the exit. The start, the check that no image of the folder runs, the quit, the kill and the wait for the exit are {{gtClass:GtLImageController}}'s. The installations of {{gtClass:GtLInstallReleaseExampleFixtures}} use me, and {{gtClass:GtLLauncherExamples}} shows what I do.
"
Class {
	#name : 'GtLExampleLauncherImageController',
	#superclass : 'GtLImageController',
	#instVars : [
		'folder',
		'environment',
		'identity'
	],
	#category : 'Gt4Llm-Operations-Images-Examples-Support',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLExampleLauncherImageController class >> folder: aLocation environment: anEnvironment [
	^ self new setFolder: aLocation environment: anEnvironment
]

{ #category : 'stopping' }
GtLExampleLauncherImageController >> forgetImageProcess [
	identity := nil
]

{ #category : 'accessing' }
GtLExampleLauncherImageController >> host [
	^ environment host
]

{ #category : 'accessing' }
GtLExampleLauncherImageController >> identity [
	^ identity
]

{ #category : 'accessing' }
GtLExampleLauncherImageController >> imageCommandIn: aStep [
	"The VM of the installation as the release layout of my host places it (GtLInstallationLayout>>#vmExecutableIn:), on the installation's image, which stays up (--no-quit: without a command an image prints its usage and quits). The VM passes the options after -- to the image; it refuses an option of its own it does not know, and exits."

	^ GtLCommand
		executable: (self host
				nativePathOf: (self host layout vmExecutableIn: self installationFolder))
		arguments: {self host
					nativePathOf: self installationFolder / 'GlamorousToolkit.image'.
				'--'.
				'--no-quit'}
]

{ #category : 'accessing' }
GtLExampleLauncherImageController >> installationFolder [
	^ environment fileAt: folder
]

{ #category : 'accessing' }
GtLExampleLauncherImageController >> installationKey [
	^ self host canonicalKeyOf: self installationFolder
]

{ #category : 'accessing' }
GtLExampleLauncherImageController >> installationLock [
	^ GtLInstallationLock in: self installationFolder fileName: 'launcher.lock'
]

{ #category : 'accessing' }
GtLExampleLauncherImageController >> lockOwner [
	^ self installationFolder
]

{ #category : 'starting' }
GtLExampleLauncherImageController >> noteSpawned: anIdentity [
	identity := anIdentity
]

{ #category : 'initialization' }
GtLExampleLauncherImageController >> setFolder: aLocation environment: anEnvironment [
	folder := aLocation.
	environment := anEnvironment
]
