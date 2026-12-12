// GIU Germany Connect - small client-side helpers.

// 1) Date order check: an <input data-after="StartDate"> must not be before the input with id "StartDate".
//    (The server checks the same rule again; this only gives quicker feedback.)
document.querySelectorAll('form').forEach(function (form) {
    form.addEventListener('submit', function (e) {
        var ok = true;
        form.querySelectorAll('input[data-after]').forEach(function (end) {
            var start = form.querySelector('#' + end.dataset.after);
            var msg = form.querySelector('[data-order-msg-for="' + end.id + '"]');
            var wrong = start && start.value && end.value && end.value < start.value;
            end.classList.toggle('is-invalid', !!wrong);
            if (msg) msg.textContent = wrong ? 'This date must be on or after the start date.' : '';
            if (wrong) ok = false;
        });
        if (!ok) { e.preventDefault(); e.stopImmediatePropagation(); }
    });
});

// 2) Show only the fields of the chosen role on the "Add user" page.
var roleSelect = document.getElementById('Role');
if (roleSelect) {
    var showRoleFields = function () {
        document.querySelectorAll('[data-role-fields]').forEach(function (box) {
            box.classList.toggle('d-none', box.dataset.roleFields !== roleSelect.value);
        });
    };
    roleSelect.addEventListener('change', showRoleFields);
    showRoleFields();
}

// 3) Ask before actions that cannot be undone (buttons with data-confirm="...").
document.querySelectorAll('[data-confirm]').forEach(function (button) {
    button.addEventListener('click', function (e) {
        if (!confirm(button.dataset.confirm)) e.preventDefault();
    });
});

// 4) Simple client-side filter for tables: <input data-filter-table="tableId">
document.querySelectorAll('[data-filter-table]').forEach(function (input) {
    var table = document.getElementById(input.dataset.filterTable);
    input.addEventListener('input', function () {
        var q = input.value.toLowerCase();
        table.querySelectorAll('tbody tr').forEach(function (tr) {
            tr.style.display = tr.textContent.toLowerCase().indexOf(q) >= 0 ? '' : 'none';
        });
    });
});

// 5) Login page: clicking a demo account fills the email (and the demo password) and focuses the button.
document.querySelectorAll('[data-demo-email]').forEach(function (btn) {
    btn.addEventListener('click', function () {
        var email = document.getElementById('Email'), pwd = document.getElementById('Password');
        if (email) email.value = btn.dataset.demoEmail;
        if (pwd) pwd.value = 'Giu@2026';
        var submit = document.querySelector('form button[type=submit]');
        if (submit) submit.focus();
    });
});

// 6) Success messages close themselves after a few seconds (error messages stay until closed).
document.querySelectorAll('.flash-success').forEach(function (el) {
    setTimeout(function () { if (window.bootstrap) bootstrap.Alert.getOrCreateInstance(el).close(); }, 6000);
});
