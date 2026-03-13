#Include "TOTVS.ch"
 
Static cCorEmp02 := "0B9BBF"
Static cCorEmp01 := "F39C12"
  
//Foi criado como static, para ficar só nesse prw, mas ser possível alterar a variável padrão
Static oLabelChk := Nil


/*/{Protheus.doc} User Function ChkExec
Ponto de entrada acionado ao abrir alguma rotina do Protheus
@type  Function
@author 
@since 
@history    GAP584 -  Incluir informações na Solicitação de Remessa - DAC 11/03/2026
/*/
User Function ChkExec()
Local _cFuncao   := Alltrim(Upper(PARAMIXB))
Local _lRet := .T.
    //providenciar msg de F3 e F2 no cabçalho
    if "MATA094" $ _cFuncao  //FWIsInCallStack("MATA094")
        ZChkExecTX(_cFuncao)
    Endif
Return _lRet
  
/*/{Protheus.doc} User Function MBRWBTN
Ponto de entrada acionado ao clicar em algum botão de um browse MVC ou comum
@type   Function
@author 
@since 
@history  
/*/
/*
User Function MBRWBTN()
Local _aArea  := GetArea()
Local _aDados := {}
  
    _aDados := ZAltTexto(oLabelChk, _cFuncao)
    oLabelChk:SetText(_aDados[1])
    oLabelChk:SetCSS(_aDados[2])
 
    RestArea(_aArea)
Return Nil
*/


Static Function ZChkExecTX(_cFuncao)
Local _aArea := GetArea()
Local _nPos
Local _cCSS
Local _aDados := {}
//Busca a tela e os objetos dentro dela

Local _nAtuPvt
Local _oPai       := GetWndDefault()
Local _aControles := _oPai:aControls
  
    //Percorre todos os objetos da tela
    For _nPos := 1 To Len(_aControles)
        _nAtuPvt := _nPos
        _cCSS := _aControles[_nPos]:GetCSS()
  
        //Se for um botão e for o de data (função GETSDIINFO)
        //Foi feito no botão de data, pois nos controles depois ele é sobreposto para o de filial conforme oMsgItemX
        If ZValObject("_aControles[_nAtuPvt]:bLClicked") != "U" .And.;
            ZValObject("_aControles[_nAtuPvt]:cCaption") != "U" .And.;
            ZValObject("_aControles[_nAtuPvt]:cTitle") != "U" .And.;
            _aControles[_nAtuPvt]:cCaption == _aControles[_nAtuPvt]:cTitle .And.;
            cToD(_aControles[_nAtuPvt]:cCaption) == dDataBase
              _aControles[_nAtuPvt]:SetCSS(ZChkExecBT())
        ElseIf "TSAY" $ Upper(_cCSS)
            _aDados := ZAltTexto(_aControles[_nAtuPvt], _cFuncao)
            _aControles[_nAtuPvt]:SetText(_aDados[1])
            _aControles[_nAtuPvt]:SetCSS(_aDados[2])
            oLabelChk := _aControles[_nAtuPvt]
        EndIf
    Next
  
    RestArea(_aArea)
Return


//retornar o valor do objeto
Static Function ZValObject(cVar)
Return Type(cVar)
  

//alterar texto
Static Function ZAltTexto(oObjeto, _cFuncao)
Local _aDados := {}
Local _cTexto := ""
Local _cCSS   := ""
  
    //Retira a cidade do texto
    _cTexto := oObjeto:cCaption
 
    /* exemplo de mudança de cor
    //Referencia: https://stackoverflow.com/questions/66277783/gradient-color-for-text-of-qlabel-qt-c
    //amarelo
    If SubStr(cFilAnt, 1, 2) == "01"
        _cCSS := "TSay { margin: 2px; color: #" + cCorEmp01 + "; font: 20px Arial; background: qlineargradient( x1:0 y1:0.75, x2:0 y2:1, stop:0 yellow, stop:1 grey);  }"
        _cTexto += cFil01
  
    //Senão, será azul
    Else
        _cCSS := "TSay { margin: 2px; color: #" + cCorEmp02 + "; font: 20px Arial; background: qlineargradient( x1:0 y1:0.75, x2:0 y2:1, stop:0 cyan, stop:1 grey); }"
        _cTexto += cFil02
    EndIf
    */
    if "MATA094" $ _cFuncao
        _cTexto += "  | Remessa [F2]Aprovadores  [F3]Documento "
    Endif 
    Aadd(_aDados, _cTexto)
    Aadd(_aDados, _cCSS)
Return _aDados
  
/*/{Protheus.doc} User Function ZChkExecBT
Função para alterar a cor de texto do botão de filial no topo da tela do Protheus
@type   Function
@author 
@since  
@version 
/*/
  
Static Function ZChkExecBT(_Funcao)
Local _cCSS  := ''                          As Character
      
    //Monta o estilo do CSS
    _cCSS := 'TButton { '
    _cCSS += '    font-weight: bold;'
    //_cCSS += '    font-size: 12pt;'
    _cCSS += '    color: #DC3545;' //Vermelho
    //_cCSS += '    color: #17A2B8;' //Azul
    //_cCSS += '    color: #4C4C4C;' //Cinza padrão
    _cCSS += '    border-left: 1px solid #DEE0DD;'
    _cCSS += '    border-right: none;'
    _cCSS += '    border-top: none;'
    _cCSS += '    border-bottom: none;'
    _cCSS += '    background: transparent;'
    _cCSS += '    margin-top: 5px;'
    _cCSS += '    margin-bottom: 5px;'
    _cCSS += '}'
  
Return _cCSS
