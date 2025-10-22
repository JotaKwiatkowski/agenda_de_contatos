import 'dart:io';
import 'package:agenda_de_contatos/database/helper/contact_helper.dart';
import 'package:agenda_de_contatos/database/model/contact_model.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';

class ContactPage extends StatefulWidget {
  final Contact? contact;

  const ContactPage({Key? key, this.contact}) : super(key: key);

  @override
  _ContactPageState createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> {
  Contact? _editContact;
  bool _userEdited = false;
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _imgController = TextEditingController();
  final ContactHelper _helper = ContactHelper();
  final ContactHelper helper = ContactHelper();
  final phoneMask = MaskTextInputFormatter(
    mask: '(##) #####-####',
    filter: {"#": RegExp(r'[0-9]')},
  );

  // ImagePicker instance
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.contact == null) {
      _editContact = Contact(name: "", email: "", phone: "", img: null);
    } else {
      _editContact = widget.contact;
      _nameController.text = _editContact?.name ?? '';
      _emailController.text = _editContact?.email ?? '';
      _phoneController.text = _editContact?.phone ?? '';
      _imgController.text = _editContact?.img ?? '';
    }
  }

  // validar email
  bool _isValidEmail(String email) {
    final regex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$');
    return regex.hasMatch(email);
  }

  void _confirmarExcluir() async {
    if (_editContact == null) return;

    bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Excluir contato"),
        content: Text(
          "Deseja realmente excluir o contato '${_editContact!.name}'?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false), // cancelar
            child: const Text("Cancelar"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true), // confirmar
            child: const Text("Excluir", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    // 🔹 Só exclui se o usuário confirmar
    if (confirmar == true) {
      if (_editContact?.id != null) {
        await helper.deleteContact(_editContact!.id!);
        Navigator.pop(context, true); // volta à tela anterior
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Erro: Contato sem ID válido para exclusão."),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: Text(_editContact?.name ?? "Novo Contato"),
        centerTitle: true,
        actions: [
          if (_editContact?.id != null)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _confirmarExcluir,
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _saveContact();
        },
        child: const Icon(Icons.save),
        backgroundColor: Colors.blue,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(10.0),
        child: Column(
          children: <Widget>[
            GestureDetector(
              onTap: () => _selectImage(),
              child: Container(
                width: 140.0,
                height: 140.0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  image: DecorationImage(
                    image:
                        _editContact?.img != null &&
                            _editContact!.img!.isNotEmpty
                        ? FileImage(File(_editContact!.img!))
                        : AssetImage("assets/imgs/image.png") as ImageProvider,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(labelText: "Nome"),
              onChanged: (text) {
                _userEdited = true;
                setState(() {
                  _editContact?.name = text;
                });
              },
            ),
            TextField(
              controller: _emailController,
              decoration: InputDecoration(labelText: "Email"),
              onChanged: (text) {
                _userEdited = true;
                setState(() {
                  _editContact?.email = text;
                });
              },
              keyboardType: TextInputType.emailAddress,
            ),
            TextField(
              controller: _phoneController,
              decoration: InputDecoration(labelText: "Telefone"),
              onChanged: (text) {
                _userEdited = true;
                setState(() {
                  _editContact?.phone = text;
                });
              },
              keyboardType: TextInputType.phone,
              inputFormatters: [phoneMask],
            ),
          ],
        ),
      ),
    );
  }

  // Função para selecionar a imagem
  Future<void> _selectImage() async {
    // Usando o ImagePicker para pegar uma imagem da galeria ou da câmera
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        _editContact?.img =
            image.path; // Armazenando o caminho da imagem no contato
      });
    }
  }

  // Função que salva o contato
  void _saveContact() async {
    if (_editContact?.name == null || _editContact!.name!.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("O nome é obrigatório!")));
      return;
    }

    //Validação de e-mail
    if (_editContact?.email == null || !_isValidEmail(_editContact!.email!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Por favor, insira um e-mail válido.")),
      );
      return;
    }

    //Validação de número de telefone (mínimo 10 dígitos)
    if (_editContact?.phone == null ||
        _editContact!.phone!.replaceAll(RegExp(r'[^0-9]'), '').length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("O número de telefone deve ter pelo menos 10 dígitos."),
        ),
      );
      return;
    }

    //Salvando contato (novo ou existente)
    if (_editContact?.id != null) {
      await helper.updateContact(_editContact!);
    } else {
      await helper.saveContact(_editContact!);
    }

    Navigator.pop(context, _editContact);
  }
}
