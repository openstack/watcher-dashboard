# plugin.sh - DevStack plugin.sh dispatch script watcher-dashboard

WATCHER_DASHBOARD_DIR=$(cd $(dirname $BASH_SOURCE)/.. && pwd)

function install_watcher_dashboard {
    setup_develop ${WATCHER_DASHBOARD_DIR}
}

function configure_watcher_dashboard {
    cp -a ${WATCHER_DASHBOARD_DIR}/watcher_dashboard/local/enabled/* ${DEST}/horizon/openstack_dashboard/local/enabled/
    cp -a ${WATCHER_DASHBOARD_DIR}/watcher_dashboard/conf/* ${DEST}/horizon/openstack_dashboard/conf/

    # Single non-English language code to enable in Horizon,
    # e.g. WATCHER_DASHBOARD_LANGUAGE="es"
    if [[ -n "${WATCHER_DASHBOARD_LANGUAGE:-}" ]]; then
        if ! $PYTHON -c "import sys; from django.conf.locale import LANG_INFO; sys.exit(0 if '${WATCHER_DASHBOARD_LANGUAGE}' in LANG_INFO else 1)"; then
            die $LINENO "WATCHER_DASHBOARD_LANGUAGE '${WATCHER_DASHBOARD_LANGUAGE}' is not a language known to Django"
        fi
        cat > ${DEST}/horizon/openstack_dashboard/local/local_settings.d/_99_watcher_dashboard_languages.py <<EOF
from django.conf.locale import LANG_INFO

LANGUAGES = (
    ('en', 'English'),
    ("${WATCHER_DASHBOARD_LANGUAGE}", LANG_INFO["${WATCHER_DASHBOARD_LANGUAGE}"]['name_local']),
)
EOF
    fi
}

function init_watcher_dashboard {
    # Setup alias for django-admin which could be different depending on distro
    $PYTHON ${DEST}/horizon/manage.py collectstatic --noinput
    $PYTHON ${DEST}/horizon/manage.py compress --force
}

# check for service enabled
if is_service_enabled watcher-dashboard; then

    if [[ "$1" == "stack" && "$2" == "pre-install"  ]]; then
        # Set up system services
        # no-op
        :

    elif [[ "$1" == "stack" && "$2" == "install"  ]]; then
        # Perform installation of service source
        echo_summary "Installing Watcher Dashboard"
        install_watcher_dashboard

    elif [[ "$1" == "stack" && "$2" == "post-config"  ]]; then
        # Configure after the other layer 1 and 2 services have been configured
        echo_summary "Configurng Watcher Dashboard"
        configure_watcher_dashboard
        init_watcher_dashboard

    elif [[ "$1" == "stack" && "$2" == "extra"  ]]; then
        echo_summary "Adding admin to demo project for multi-project testing"
        get_or_add_user_project_role admin admin demo
        :
    fi

    if [[ "$1" == "unstack"  ]]; then
        rm -f ${DEST}/horizon/openstack_dashboard/local/enabled/_310*
        rm -f ${DEST}/horizon/openstack_dashboard/conf/watcher*
        rm -f ${DEST}/horizon/openstack_dashboard/local/local_settings.d/_99_watcher_dashboard_languages.py

    fi

    if [[ "$1" == "clean"  ]]; then
        # Remove state and transient data
        # Remember clean.sh first calls unstack.sh
        # no-op
        :
    fi
fi
