// Import and register all your controllers from the importmap via controllers/**/*_controller
import { application } from "controllers/application"
import { eagerLoadControllersFrom } from "@hotwired/stimulus-loading"
import DraftComposerController from "shout_outs/draft_composer_controller"
eagerLoadControllersFrom("controllers", application)
application.register("draft-composer", DraftComposerController)
