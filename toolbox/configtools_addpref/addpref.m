function addpref(group, pref, value)
%ADDPREF Add a preference, erroring when the preference already exists.
if ispref(group, pref)
    error('addpref:PreferenceAlreadyExists', ...
        'addpref: the preference already exists');
end
setpref(group, pref, value);
end
