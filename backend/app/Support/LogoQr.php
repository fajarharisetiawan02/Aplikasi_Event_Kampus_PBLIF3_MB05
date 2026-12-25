<?php

namespace App\Support;

// Kotak logo EventIn untuk tengah QR tiket (60 x 60 piksel, RGBA, dipadatkan lalu base64).
// Disimpan sebagai data supaya hosting tidak perlu ekstensi GD atau berkas gambar tambahan.
class LogoQr
{
    public const SISI = 60;

    public static function rgba(): string
    {
        return gzuncompress(base64_decode(
            'eNrlmwl0VFWax19WAjaL49JnGmxb2yDS46hjgy1ICISwNDsoCkKjgii4Igw60OACAg6nURyRpdnBBWkHRRSadAiStSoJISskJGTf'.
            'U6lstbz3quo/33ffe6ECBBJM7FHqnHuq8l4t93f/33aXSFLrj6ioKH/jdW1tbc/KSuvUyuq6LaUVNebi0sr6sgoL6NlTUlaFH6Px'.
            'b+m/Wc994L5wn7hvl+tzWx8AfKj58uuSkqq+NbX175VVWvKt9TbIqoeaG7KswumU4ZSVH7fRb/Jviz5QX7hP3DfuI/dV778vM7SR'.
            '1dd4XVZRs7zKUl9P16C63HC5XB566aLmpsav/1kPj94HF/eJ+8YP7iv3+XIsV2JNK0y7saLaelRWPGJMGfefzNcWfpX7yn3mvjPD'.
            'lZiN6/llZfdYahtPsZI0dsr/c85LuLnP3HdmYJbLMev+6lNSUnJTeVVtmv5ZBT/dh+g7szCTwefF68djUFxaFeHy/ORZm5mZhZn0'.
            '+OXnHb8LiyuWyi62YffPgVU8mIWZmM1gZZ2rqqqCObbJiur+ifnrVf2ZmZiNGQ2bLi6tWKffV/HzewgmZmTWnJqaHkUlFcWUwzw/'.
            'prb8ayo5GDdPK7/q8XqP+9p7xvnZw4yCtbRicl2DDW433D8m6+XYrvR3a59r0+8RGzMyK+m8XXNbUTd1vkPpfc4qcWDF3hKs+1s5'.
            'qurVFveM53KrirVflOFNet/ZUker49CW0MWMzEo6J+q8na4v2yW7TfyZJnSbkAxppBlSaDzunpuOcosi7imq9p7CKhl3PJUu7kth'.
            '8egxPhHJ55p0vdoN7WZGZuW5hlNW0Vm+K3zQ3dL/Jqw8h+4TElFQYccRswXSwzH44GB5i8+982kppEficDLNipziRnQNT8D0tbli'.
            'zHhM2tsNZmTW8kqLUSN3KCNr5L7IYkpqFESlNeC22acx4LVMMcSWegcCx5nw6KocmLMbEZPZSM9NGP3nbPSamkh9k4Xp3fVUCoYt'.
            'ybxgoO3UmBmZleeUHcFrMLouw7grsgZTVufhphmpkMYmCjsetDiLNHchv7wJvaaYETgxGT2ezMQNT2TQcxb8xifjV08kodrqgEtV'.
            'ce+zp9FrkhlLthUjr9zZbrtmRmOu/kN43Z5Lx7q8VsG+ExZMW3teYxyaQDYbByncBF/yQ2mYCUOWnCHbVFFYYcMvJprQ5/k8jNzs'.
            'QugGJ0ZtceGWp3Pwy2lm1NQ5oCoK7n82Bf6TUnDzvHz0fCwFe6Msus5t5zXWDa6V15vT0qDiixgrpq/Lx60ziXGYWWMMS0Dw3FQs'.
            '+Og8viNfjcuqxx9ezsC9C9LF52rqnOg23oTez59H+CY3hn7gFNy3zsnFzWTPsqxNRfs/nYLuMzIxaTfwwEorpHGncDC+rs3MP4TX'.
            '45ULc0qdeHlLMfo8TbF0ODH+QYunwXNS8cJH+ThisqC+yWlMz8Wnz5U04Rdkm+/tL8GCD/NI/xjcu7QSYRtVDH3fiRGbXOj/ejmk'.
            'kBi8tjkfqz8thu/wWNzxUgGGf6Ri9BY37llWjT6zU1Fvd6MthdK18rKfGqwbDlWRbZ3WdByegDufOY0F/0M6EmNd4wVGl6rA7pBF'.
            'c9B6jEL2+dDic5AG8efi8Guy5dANCkJIW9Y3dIOM0A8V9H6W3jM0VnDfMvsMQtY76L6MEBqT0WTz/tMysTuyujnXdTSvx8t2Fmwq'.
            'otxogjQiAePePIuvYmtgbbiU0eHg9SZipCYzq+xEo0PFo7vceHidjfS0I3yzh3RzCe1YY34evtElroest2PIX5qErY/4WHsPjwlr'.
            'fMv8Isz7ML/TeA1/XbavjHJjPHpOTcLeyCrdTonRpTRraDAKTmpOut5oc4r3fZtiQ7+lFgx8tw4DVtXhgbdq8XvyyYGrrPS3FQ++'.
            'UyuuPfh2LR5aTf6+ph4D6P6DK7X7zDtmqwe9Xy7F42vz2pSf2strfF9ESgPlk0R0n5iIY8m1QnVDR2cLRkVcszucIr4avns6twF9'.
            'Hk8iu4iD3+h4+IyKo0Y+PyxW+LFoI+ka3ZPC47S/yZ6lsDj4jkmAL13v/lgqQsku+rxahsdW57YpZrWXl/2W65oHF56BNDge6w+W'.
            'iv43kWaCUdF0ZD4HNbdLaV7K5PGITrViyVbKJRSnJKqVAigv+f3RRC0BPsTXf+5pDFmUTrE7jcbSDF9i/ZeplKdfScMjC9Nx56xT'.
            'NC4J8B9H+Wx4DO5eVILbF1dgyqrcDtfX+K7D5jqRS/vPT2u2WdnLZplZ81+3qBO+jqnBcx/k4W6KY9II0iuENB1rRtdJSQgk3sDx'.
            'ScRqQv85KcIW4NaWB1fuKYT0HyewN6LCiBrIpZjeYyKPUSJ9Jh53vVKE2xdVYBLVpp3FO/v9fPgMjMVKyg9CN7sWa5lVpRqIv+ez'.
            'f1RiOtWGvdlmh5E9hpCdjkwgNjNpYxb5WAolTf9oRtAkmjOEmTD41QxaWFQp3jlo0cmFrd9QfPj99ziaWE02pcJmd6K61k71B33n'.
            'aIqR4bHou7BY8E58O6dDeY1vYVvuNz+TGBIQmVJL112axl6801dlU/6NEZw+o5mR+kbP0lCNu+u4BIS8loGZa87hlseSdK3MGPBC'.
            'mtcSOrD5EPE+cAIRSZbmXthobG+amqR9H9lz31cL8ZvFzJvdobzG15RaZIoTp+BLGmWcbxDLJLy3wcxsb2l5DUJH9kkpnGx3SKyI'.
            'MbfPSMaMd89ix5Fy5BQ1kl9r9VJCZh1uYB+merobzZXmrc/F8h35eGNbPvqRfftQ3mXfXb6zAG/uLsDj7+bAl/13rEnjXajZ88S3'.
            'Ooc3m+qowCmnhF1m5jd68WpxKS7dKuZvQTTXGfhiKl6n2BSZbKH9HUdzvqKVFfGZJpuWp0e/QfYSSnGXNPvV44m45+lk3DmT4hHF'.
            'a47D/tSC/5SEfnT9xsnESX7rz+MZpvOyvm+d7RTesyUGb2ILXrZljsV5FE82flWKrIJGysOqzqhSLpLJFh3CBzlu82dsNgfFexee'.
            'WHkW0sCTGPhCqvAHHg9+LPw4T9jz1sNlzfGKv78H+YfPGOaNRjDx/ob0Hb/iTKfxBkw+JXzyYl6DWWPkPTynYLrAeKExu9hXpNaX'.
            '5gDSoBiMWZpBv6OilmyB977WfU612wNROBRbJeZQHBeb4xXZtG94NPovLsBdS8owdnkGDYm7w/LvJbzka5kFGq+IV04t/2osF/hk'.
            'g5H+ttu1e5yb3aosNFvzaQn5YbxoYf+Zbmx5id/6b+a9PwrfxlcbGQKyg3lNWnwOTcTNz9Wi+7MWjFha2KH1RgtetucJ5svo68XH'.
            'Pu0w9HWIelnj0Oyb57tLtxfCl2Ib+yL7bq/JicRfRPZbjk0Um++ffxr+oScx6o1UbP6mHB9+bcHsv1QTZwYCqT65d9YBzF+2Ap9s'.
            'HIXUg8No8dGk5RGPuxN4L/VfWdfTrmur1Q1ajGqkuWBchlXM6Ua+noWek81a3cG11ViTeBa149CTxHNSy9fDKC+PyKI6Lo3ifAx6'.
            'T9yPyfNXYNv7k5C2/y44IwKAk7TtFU0tQoKacJ/O6ulUXtZR1m2aX7Pvuon1DNn79u/KMWtNNn77pxSRp5hR1B+kZxeK8QGU15iX'.
            'a2IpnN4TnilaEF3/3ZNf4qnFb2PHhsnIPNAXyj+6ADE6XxTxRfjC8fdAal3gjOwC5URPeBwlRo870H9TNHsW/qsIPQ1dObZyfTD4'.
            'xQx0Ha9pKHIw18pU83almpgbcwof5PqS2IMo/v3bzAOYuXAVtq6fgtT9wXAc66KxcTth8AXATozOYwGQI/xoDKhF0uv/laAcDILH'.
            'VqCXJh3Dm92Kvtx4Hni+tEn4IddSAVwjT/DiG2XStGV+mgfdSOtz/Z46RTmVaqyw44jc+RBgIrbvDT4/Tb9jBp8/lGO+UJjTaMf8'.
            '4PzUH+rJOXCXx1xUDXZQ/m0RnxXBKrQl9sNxFE8Gxwr9hf3yusQjVFvSOswvpyUibEkGlu0owDfxVSikNckGWv8oq7ZhxY5CBNI6'.
            '0Jb3p8IT5QP70UDB4s11MacSGQh5H41L3KvtWp9sD++5MieCpiTDj2yT57CGPTMzz4t4HXEwzeX8aV5724wkTPhzFlZ/UojjyTWo'.
            'tNhbxGgP2QPHbVXRatHFW4rE+kHWgWB4jktC0xaMrK/Q2A9qpMbr3CHBXXZci42q7YqxuV3zBZ23rsmF3rQ+xvsbX0ZX03Vt3mLE'.
            'KrdLFn+nn6sj9pZ8LlXPUXoeduh5i1/zuk9xhRW+YZlYsvxFEZeExt68wlf119/5Qz7YBfJfSV/zog7XV9NYgx69Igc+D8fiibXn'.
            'BAvnWCPvGjqz7sxnp9zb1EqNJeoRWRbc/BlrXRP5QSYmv7BG5BmOTcJumfM46XrUD/KX5Mf7iHUnvd5GbYc/aUx6R8+FK20dPDXJ'.
            'HRKvvNfCdkTUiPlqEO0F8L4Oa9fY5GjBYb8MmxgP/Z7tonEQa0SJlfAZlIbn31gmeO0coyL9NS2/oLbbX/DJ23013p0ar3jeTvb/'.
            'McXov48yTuhckbct+yke3a5tTjf6L8gUzMHPpIq9EGbm/rOeIl7rWhv226TXWVyDwS1fmCtR43WeqBQrzYEofg/JwNebh2u8R7to'.
            'eu4O0Lh26cw7A+DcTfd2B4nXzOuke87NxHt05FX1Zda27pcZ84/jqQ3wG6PFYK73Y9KtLfyUuRTFqLHUZj92OBRk0/z3m7garNpX'.
            'hEffOYvfzaU9kjFUUw3KQthzm6DQcRLnIWLayywUg5ltTxCce7oSJ8WonaTlNgnyFkn4LzMrB35L+WsCPJaUq/Lq+2Vt3g81mDd/'.
            'WyX2EKQRJnSbmIRn1ufRXLcWFRSHeW7bQDVkHuXjI6YavPd5MWaszsZ9806jB6/V8Trkw9G0DhKtPQ87gyFz9qDs8K1wfR0I+65u'.
            'mn67/UQMdv5VazKxKp/dDOXwYKofX4Irdw/cllQqc2zt2g9t7363wfz59xbcOu2UWIuShsaLmum2WSm47/l03EN7Kb2mJGo1Bu3t'.
            'SgO+h/TQSVFv8Pz1X588hcGLMjGP1sN2fTQd9iN+8OynOLVFZyOflPfdAOWrf6d6YhZcmR/AXRFDNWNVKzTuq+Ujr/3u9p9nMJh5'.
            'D/6ljYX49ZMpom6UQoh7EOk3OE7UWbyvewft24b/1xm8sqkA249WwXS2EdX1Xscx82ZD+YRs9Ytgyq3j4EpZAXfRIXgacluJPR7t'.
            'Oq8NeNp8fOrCeYZrPK9y8d7g0cQ6mrdVYNVnJVj/ZTn+Fm1BRoENjXZXKzFQ2ytW6ba77jx1v6m1E5E6m+uajyB4n1f5IeeRLrf3'.
            'e7WzR/z+Vs+cCLvU2TwddvStxXmkjjhvZuztG0wGF59naNN5Gk+nHutrcd7sejtPeL2dF73ezgNfj+e9r7fz/Nfj/2tcj/+Pcz3+'.
            'v9XP/f/p/g/LloHm'
        ));
    }
}
