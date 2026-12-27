"
I am the image endpoint of the example launcher: the image of one installation folder, a process of my environment's host.

I say only where the image runs from and how I keep its process: the command (the VM where the release layout of my host puts it, on the installation's image, which stays up with --no-quit), the installation lock (launcher.lock in the folder, {{gtClass:GtLInstallationLock}}) whose owner is the folder, and the identity I note at the spawn and forget at the exit. The start, the check that no image of the folder runs, the quit, the kill and the wait for the exit are {{gtClass:GtLProcessImageEndpoint}}'s. The installations of {{gtClass:GtLInstallReleaseExampleFixtures}} use me, and {{gtClass:GtLLauncherExamples}} shows what I do.
"
Class {
	#name : 'GtLExampleLauncherEndpoint',
	#superclass : 'GtLProcessImageEndpoint',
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
GtLExampleLauncherEndpoint class >> folder: aLocation environment: anEnvironment [
	^ self new setFolder: aLocation environment: anEnvironment
]

{ #category : 'stopping' }
GtLExampleLauncherEndpoint >> forgetImageProcess [
	identity := nil
]

{ #category : 'accessing' }
GtLExampleLauncherEndpoint >> host [
	^ environment host
]

{ #category : 'accessing' }
GtLExampleLauncherEndpoint >> identity [
	^ identity
]

{ #category : 'accessing' }
GtLExampleLauncherEndpoint >> imageCommandIn: aStep [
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
GtLExampleLauncherEndpoint >> installationFolder [
	^ environment fileAt: folder
]

{ #category : 'accessing' }
GtLExampleLauncherEndpoint >> installationKey [
	^ self host canonicalKeyOf: self installationFolder
]

{ #category : 'accessing' }
GtLExampleLauncherEndpoint >> installationLock [
	^ GtLInstallationLock in: self installationFolder fileName: 'launcher.lock'
]

{ #category : 'accessing' }
GtLExampleLauncherEndpoint >> lockOwner [
	^ self installationFolder
]

{ #category : 'starting' }
GtLExampleLauncherEndpoint >> noteSpawned: anIdentity [
	identity := anIdentity
]

{ #category : 'initialization' }
GtLExampleLauncherEndpoint >> setFolder: aLocation environment: anEnvironment [
	folder := aLocation.
	environment := anEnvironment
]
