//Bibliotecas
#Include "TOTVS.ch"
 
/*/{Protheus.doc} LogDataload
Classe para gerar um log genérico de arquivo txt
@author 
@since 29/12/2021
@example
    //Variáveis usadas
    cPasta   := "C:\logs\"
    cArquivo := "log.txt"
    lHora    := .T.
 
    //Cria o log
    oLogGen  := LogDataload():New(cPasta, cArquivo, lHora)
 
    //Adiciona um texto
    oLogGen:AddText("Usuário clicou no botão Confirmar")
 
    //Encerra e mostra o txt
    oLogGen:Finish()
/*/
 
Class LogDataload
    //Atributos
    Data cDirectory
    Data cFileName
    Data lShowTime
    Data oFWriter
    Data lOpenFile
 
    //Métodos
    Method New() CONSTRUCTOR
    Method AddText()
    Method Finish()
EndClass
 
Method New(cDir, cFile, lShow, lOpen) Class LogDataload
    Default cDir  := GetTempPath()
    Default cFile := "log_" + dToS(Date()) + "_" + StrTran(Time(), ":", "-") + ".txt"
    Default lShow := .T.
    Default lOpen := .T.
 
    //Se a pasta não existir, cria ela
    If ! ExistDir(cDir)
        MakeDir(cDir)
    EndIf
 
    //Define os atributos
    ::cDirectory := cDir
    ::cFileName  := cFile
    ::lShowTime  := lShow
    ::lOpenFile  := lOpen
 
    //Cria o arquivo de logs
    ::oFWriter := FWFileWriter():New(::cDirectory + ::cFileName, .T.)
      
    //Se houve falha ao criar, mostra a mensagem
    If ! ::oFWriter:Create()
        Final("Houve um erro ao criar o arquivo - " + ::oFWriter:Error():Message)
     
    //Senão, no log escreve um cabeçalho para identificar a rotina
    Else
        ::oFWriter:Write("Código do Usuário: " + RetCodUsr() + CRLF)
        ::oFWriter:Write("Nome do Usuário:   " + UsrRetName(RetCodUsr()) + CRLF)
        ::oFWriter:Write("Função (FunName):  " + FunName() + CRLF)
        ::oFWriter:Write("Ambiente:          " + GetEnvServer() + CRLF)
        ::oFWriter:Write(CRLF)
        ::oFWriter:Write("Log iniciado, data [" + dToC(Date()) + "] e hora [" + Time() + "]" + CRLF)
        ::oFWriter:Write("--" + CRLF)
        ::oFWriter:Write(CRLF)
    EndIf
Return Self
 
Method AddText(cText) Class LogDataload
    Default cText := ""
 
    //Se for mostrar a hora, adiciona ela a esquerda
    If ::lShowTime
        cText := "[" + Time() + "] " + cText
    EndIf
 
    //Escreve o texto do log
    ::oFWriter:Write(cText + CRLF)
Return
 
Method Finish() Class LogDataload
    //Mostra um texto no fim do arquivo
    ::oFWriter:Write(CRLF)
    ::oFWriter:Write("--" + CRLF)
    ::oFWriter:Write("Log encerrado, data [" + dToC(Date()) + "] e hora [" + Time() + "]")
 
    //Encerra o arquivo
    ::oFWriter:Close()
 
    //Se não for via job/webservice e tiver definido para abrir o arquivo
    If ! IsBlind() .And. ::lOpenFile
        ShellExecute("OPEN", ::cFileName, "", ::cDirectory, 1)
    EndIf
Return
